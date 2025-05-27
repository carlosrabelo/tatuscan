package service_test

import (
	"context"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/carlosrabelo/tatuscan/api/api/internal/model"
	"github.com/carlosrabelo/tatuscan/api/api/internal/service"
	"github.com/carlosrabelo/tatuscan/api/api/internal/store"
)

func newTestService(t *testing.T) *service.Service {
	t.Helper()
	path := filepath.Join(t.TempDir(), "test.db")
	st, err := store.Open(path)
	if err != nil {
		t.Fatalf("open store: %v", err)
	}
	t.Cleanup(func() { _ = st.Close() })
	svc, err := service.New(st, "America/Cuiaba")
	if err != nil {
		t.Fatalf("new service: %v", err)
	}
	return svc
}

func sampleData(id, host string) map[string]any {
	return map[string]any{
		"machine_id":      id,
		"hostname":        host,
		"ip":              "192.168.1.10",
		"os":              "linux",
		"os_version":      "Ubuntu 22.04",
		"cpu_percent":     12.5,
		"memory_total_mb": 8192,
		"memory_used_mb":  2048,
	}
}

func TestCreateAndList(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()

	_, created, err := svc.CreateOrUpdate(ctx, sampleData("m1", "zebra"))
	if err != nil || !created {
		t.Fatalf("create: created=%v err=%v", created, err)
	}
	_, created, err = svc.CreateOrUpdate(ctx, sampleData("m2", "alpha"))
	if err != nil || !created {
		t.Fatalf("create2: created=%v err=%v", created, err)
	}

	list, err := svc.ListAll(ctx, "hostname", "asc")
	if err != nil {
		t.Fatal(err)
	}
	if len(list) != 2 || list[0].Hostname != "alpha" || list[1].Hostname != "zebra" {
		t.Fatalf("unexpected list: %+v", list)
	}
}

func TestUpsertUpdates(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	_, _, err := svc.CreateOrUpdate(ctx, sampleData("m1", "host1"))
	if err != nil {
		t.Fatal(err)
	}
	data := sampleData("m1", "host1-updated")
	data["cpu_percent"] = 50.0
	inv, created, err := svc.CreateOrUpdate(ctx, data)
	if err != nil || created {
		t.Fatalf("upsert: created=%v err=%v", created, err)
	}
	if inv.Hostname != "host1-updated" || inv.CPUPercent != 50.0 {
		t.Fatalf("unexpected inv: %+v", inv)
	}
	if inv.UpdatedAt == nil {
		t.Fatal("expected updated_at")
	}
}

func TestCreateTruncatesUTF8Hostname(t *testing.T) {
	svc := newTestService(t)
	data := sampleData("m1", strings.Repeat("á", 120))
	inv, _, err := svc.CreateOrUpdate(context.Background(), data)
	if err != nil {
		t.Fatal(err)
	}
	if got := []rune(inv.Hostname); len(got) != 100 {
		t.Fatalf("hostname runes=%d want 100", len(got))
	}
}

func TestMissingRequired(t *testing.T) {
	svc := newTestService(t)
	_, _, err := svc.CreateOrUpdate(context.Background(), map[string]any{"hostname": "x"})
	if err == nil {
		t.Fatal("expected validation error")
	}
	se, ok := err.(*service.Error)
	if !ok || se.StatusCode != 400 {
		t.Fatalf("unexpected err: %v", err)
	}
}

func TestRejectNullRequired(t *testing.T) {
	svc := newTestService(t)
	data := sampleData("m1", "host1")
	data["hostname"] = nil
	if _, _, err := svc.CreateOrUpdate(context.Background(), data); err == nil {
		t.Fatal("expected validation error for null hostname")
	}
	data = sampleData("m1", "   ")
	if _, _, err := svc.CreateOrUpdate(context.Background(), data); err == nil {
		t.Fatal("expected validation error for empty hostname")
	}
}

func TestUpsertPreservesOptionalFields(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	created, _, err := svc.CreateOrUpdate(ctx, sampleData("m1", "host1"))
	if err != nil {
		t.Fatal(err)
	}
	if created.OSVersion == nil || *created.OSVersion != "Ubuntu 22.04" {
		t.Fatalf("os_version: %v", created.OSVersion)
	}
	if created.MemoryUsedMB == nil || *created.MemoryUsedMB != 2048 {
		t.Fatalf("memory_used_mb: %v", created.MemoryUsedMB)
	}

	partial := map[string]any{
		"machine_id": "m1", "hostname": "host1", "ip": "192.168.1.10",
		"os": "linux", "cpu_percent": 20.0, "memory_total_mb": 8192,
	}
	inv, createdFlag, err := svc.CreateOrUpdate(ctx, partial)
	if err != nil || createdFlag {
		t.Fatalf("upsert: created=%v err=%v", createdFlag, err)
	}
	if inv.OSVersion == nil || *inv.OSVersion != "Ubuntu 22.04" {
		t.Fatalf("os_version cleared: %v", inv.OSVersion)
	}
	if inv.MemoryUsedMB == nil || *inv.MemoryUsedMB != 2048 {
		t.Fatalf("memory_used_mb cleared: %v", inv.MemoryUsedMB)
	}
}

func TestGetDeleteNotFound(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	_, err := svc.GetByID(ctx, "missing")
	if err == nil {
		t.Fatal("expected not found")
	}
	if err := svc.Delete(ctx, "missing"); err == nil {
		t.Fatal("expected not found on delete")
	}
}

func TestPartialUpdateActivationOnly(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	_, _, err := svc.CreateOrUpdate(ctx, sampleData("m1", "host1"))
	if err != nil {
		t.Fatal(err)
	}
	inv, err := svc.PartialUpdate(ctx, "m1", map[string]any{"computer_activation": "2020-01-15"})
	if err != nil {
		t.Fatal(err)
	}
	if inv.ComputerActivation == nil {
		t.Fatal("expected activation")
	}
	// only computer_activation → updated_at not bumped
	if inv.UpdatedAt != nil {
		t.Fatalf("updated_at should remain nil, got %v", inv.UpdatedAt)
	}
}

func TestRoomPreservedWhenOmitted(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	data := sampleData("m1", "host1")
	data["room"] = "lab-01"
	if _, _, err := svc.CreateOrUpdate(ctx, data); err != nil {
		t.Fatal(err)
	}
	data2 := sampleData("m1", "host1-b")
	// no room key → keep previous
	inv, created, err := svc.CreateOrUpdate(ctx, data2)
	if err != nil || created {
		t.Fatalf("upsert: created=%v err=%v", created, err)
	}
	if inv.Room == nil || *inv.Room != "lab-01" {
		t.Fatalf("room should stay lab-01, got %+v", inv.Room)
	}
	before := inv.UpdatedAt
	inv, err = svc.PartialUpdate(ctx, "m1", map[string]any{"room": ""})
	if err != nil {
		t.Fatal(err)
	}
	if inv.Room != nil {
		t.Fatalf("room should clear, got %v", *inv.Room)
	}
	if (before == nil) != (inv.UpdatedAt == nil) {
		t.Fatalf("room-only patch must not change updated_at presence")
	}
	if before != nil && inv.UpdatedAt != nil && !before.Equal(*inv.UpdatedAt) {
		t.Fatalf("room-only patch must not bump updated_at")
	}
}

func TestDistributions(t *testing.T) {
	svc := newTestService(t)
	ctx := context.Background()
	hosts := []struct{ id, host, osName string }{
		{"m1", "ha", "linux"},
		{"m2", "hb", "linux"},
		{"m3", "hc", "windows"},
	}
	for _, h := range hosts {
		d := sampleData(h.id, h.host)
		d["os"] = h.osName
		d["os_version"] = h.osName + "-v"
		d["computer_activation"] = "2018-06-01"
		if _, _, err := svc.CreateOrUpdate(ctx, d); err != nil {
			t.Fatal(err)
		}
	}
	osDist, err := svc.OSDistribution(ctx)
	if err != nil || len(osDist) < 2 {
		t.Fatalf("os dist: %+v err=%v", osDist, err)
	}
	ver, err := svc.VersionDistribution(ctx, 8)
	if err != nil || len(ver) < 2 {
		t.Fatalf("ver dist: %+v err=%v", ver, err)
	}
	age, err := svc.AgeDistribution(ctx)
	if err != nil || len(age) != 5 {
		t.Fatalf("age dist: %+v err=%v", age, err)
	}
	total := 0
	for _, a := range age {
		total += a.Count
	}
	if total != 3 {
		t.Fatalf("expected 3 aged machines, got %d", total)
	}

	online, err := svc.OnlineDistribution(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if online.Online != 3 || online.Offline != 0 || online.Rule != "same_calendar_day" {
		t.Fatalf("online stats: %+v", online)
	}
}

func TestOnlineDistributionSameCalendarDay(t *testing.T) {
	path := filepath.Join(t.TempDir(), "test.db")
	st, err := store.Open(path)
	if err != nil {
		t.Fatalf("open store: %v", err)
	}
	t.Cleanup(func() { _ = st.Close() })
	svc, err := service.New(st, "America/Cuiaba")
	if err != nil {
		t.Fatalf("new service: %v", err)
	}
	loc := svc.Location()
	now := time.Now().In(loc)
	yesterday := now.AddDate(0, 0, -1)

	ctx := context.Background()
	if err := st.Insert(ctx, model.Inventory{
		MachineID: "old", Hostname: "old-host", IP: "10.0.0.1", OS: "linux",
		CPUPercent: 1, MemoryTotalMB: 1024, CreatedAt: yesterday,
	}); err != nil {
		t.Fatal(err)
	}
	if err := st.Insert(ctx, model.Inventory{
		MachineID: "new", Hostname: "new-host", IP: "10.0.0.2", OS: "linux",
		CPUPercent: 1, MemoryTotalMB: 1024, CreatedAt: now,
	}); err != nil {
		t.Fatal(err)
	}

	stats, err := svc.OnlineDistribution(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if stats.Online != 1 || stats.Offline != 1 || stats.Rule != "same_calendar_day" {
		t.Fatalf("want 1 online / 1 offline, got %+v", stats)
	}
}
