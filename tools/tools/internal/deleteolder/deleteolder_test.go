package deleteolder

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/carlosrabelo/tatuscan/tools/tools/internal/apiclient"
	"github.com/carlosrabelo/tatuscan/tools/tools/internal/i18n"
)

func strp(s string) *string { return &s }

func TestSortNewestFirst(t *testing.T) {
	recs := []apiclient.Machine{
		{MachineID: "old", UpdatedAt: strp("2020-01-01T00:00:00Z")},
		{MachineID: "new", UpdatedAt: strp("2024-06-01T12:00:00Z")},
		{MachineID: "mid", CreatedAt: strp("2022-01-01T00:00:00Z")},
	}
	got := sortNewestFirst(recs)
	if got[0].MachineID != "new" || got[2].MachineID != "old" {
		t.Fatalf("order: %s %s %s", got[0].MachineID, got[1].MachineID, got[2].MachineID)
	}
}

func TestProcessDryRunAndDelete(t *testing.T) {
	var deleted []string
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/machines", func(w http.ResponseWriter, r *http.Request) {
		_ = json.NewEncoder(w).Encode(map[string]any{
			"items": []map[string]any{
				{"machine_id": "keep", "hostname": "pc", "updated_at": "2024-01-02T00:00:00Z"},
				{"machine_id": "drop", "hostname": "pc", "updated_at": "2020-01-01T00:00:00Z"},
				{"machine_id": "solo", "hostname": "other", "updated_at": "2024-01-01T00:00:00Z"},
			},
		})
	})
	mux.HandleFunc("DELETE /api/machines/{id}", func(w http.ResponseWriter, r *http.Request) {
		deleted = append(deleted, r.PathValue("id"))
		w.WriteHeader(http.StatusOK)
	})
	srv := httptest.NewServer(mux)
	t.Cleanup(srv.Close)
	c := apiclient.New(srv.URL+"/api", "")

	dry, err := Process(context.Background(), c, true, io.Discard, i18n.New(i18n.EN))
	if err != nil {
		t.Fatal(err)
	}
	if dry.DuplicateHosts != 1 || dry.Marked != 1 || dry.Removed != 0 || len(deleted) != 0 {
		t.Fatalf("dry-run: %+v deleted=%v", dry, deleted)
	}

	live, err := Process(context.Background(), c, false, io.Discard, i18n.New(i18n.EN))
	if err != nil {
		t.Fatal(err)
	}
	if live.Removed != 1 || strings.Join(deleted, ",") != "drop" {
		t.Fatalf("live: %+v deleted=%v", live, deleted)
	}
}

func TestProcessInactiveDays(t *testing.T) {
	now := time.Date(2026, 12, 18, 12, 0, 0, 0, time.UTC)
	stale100 := now.Add(-100 * 24 * time.Hour).Format(time.RFC3339)
	recent10 := now.Add(-10 * 24 * time.Hour).Format(time.RFC3339)

	var deleted []string
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/machines", func(w http.ResponseWriter, r *http.Request) {
		_ = json.NewEncoder(w).Encode(map[string]any{
			"items": []map[string]any{
				{"machine_id": "fresh", "hostname": "pc-ok", "updated_at": recent10},
				{"machine_id": "stale", "hostname": "pc-old", "updated_at": stale100},
				{"machine_id": "stale-created", "hostname": "pc-old2", "created_at": stale100},
				{"machine_id": "dup-old", "hostname": "pc-dup", "updated_at": stale100},
				{"machine_id": "dup-new", "hostname": "pc-dup", "updated_at": recent10},
			},
		})
	})
	mux.HandleFunc("DELETE /api/machines/{id}", func(w http.ResponseWriter, r *http.Request) {
		deleted = append(deleted, r.PathValue("id"))
		w.WriteHeader(http.StatusOK)
	})
	srv := httptest.NewServer(mux)
	t.Cleanup(srv.Close)
	c := apiclient.New(srv.URL+"/api", "")

	opts := Options{DryRun: true, InactiveDays: 90, Now: now}
	dry, err := ProcessWithOptions(context.Background(), c, opts, io.Discard, i18n.New(i18n.EN))
	if err != nil {
		t.Fatal(err)
	}
	if dry.DuplicateHosts != 1 || dry.Inactive != 2 || dry.Marked != 3 || len(deleted) != 0 {
		t.Fatalf("dry: %+v deleted=%v", dry, deleted)
	}

	opts.DryRun = false
	live, err := ProcessWithOptions(context.Background(), c, opts, io.Discard, i18n.New(i18n.EN))
	if err != nil {
		t.Fatal(err)
	}
	if live.DuplicateHosts != 1 || live.Inactive != 2 || live.Removed != 3 {
		t.Fatalf("live: %+v deleted=%v", live, deleted)
	}
	got := strings.Join(deleted, ",")
	if !strings.Contains(got, "dup-old") || !strings.Contains(got, "stale") || !strings.Contains(got, "stale-created") || strings.Contains(got, "fresh") {
		t.Fatalf("unexpected deleted ids: %v", deleted)
	}
}
