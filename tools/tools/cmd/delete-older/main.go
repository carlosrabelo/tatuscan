package main

import (
	"context"
	"flag"
	"fmt"
	"log/slog"
	"os"

	"github.com/carlosrabelo/tatuscan/tools/tools/internal/apiclient"
	"github.com/carlosrabelo/tatuscan/tools/tools/internal/deleteolder"
	"github.com/carlosrabelo/tatuscan/tools/tools/internal/i18n"
)

// Set by .make/build.sh via -ldflags "-X main.version=…".
var version = "dev"

func main() {
	if err := run(); err != nil {
		slog.Error("delete-older failed", "err", err)
		os.Exit(1)
	}
}

func run() error {
	apiBase := flag.String("api-base", "", "API base URL (default: TATUSCAN_URL or localhost)")
	logLevel := flag.String("log-level", "INFO", "log level")
	dryRun := flag.Bool("dry-run", false, "print deletes without calling the API")
	inactiveDays := flag.Int("inactive-days", 0, "also delete machines without check-in for N days (ex.: 90; 0 = disabled)")
	flag.Parse()
	_ = apiclient.LoadDotEnv(".env")
	if err := apiclient.SetLogLevel(*logLevel); err != nil {
		return err
	}
	slog.Debug("build version", "version", version)
	cat := i18n.FromEnv()
	c := apiclient.New(apiclient.ResolveAPIBase(*apiBase), apiclient.ResolveToken())
	res, err := deleteolder.ProcessWithOptions(context.Background(), c, deleteolder.Options{
		DryRun:       *dryRun,
		InactiveDays: *inactiveDays,
	}, os.Stdout, cat)
	if err != nil {
		return err
	}
	fmt.Println(cat.T("delete.hosts", res.DuplicateHosts))
	if *inactiveDays > 0 {
		fmt.Println(cat.T("delete.stale_total", *inactiveDays, res.Inactive))
	}
	if *dryRun {
		fmt.Println(cat.T("delete.dry", res.Marked))
	} else {
		fmt.Println(cat.T("delete.removed", res.Removed))
	}
	for _, line := range res.Errors {
		fmt.Printf(" - %s\n", line)
	}
	return nil
}
