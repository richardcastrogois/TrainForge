package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"github.com/jackc/pgx/v5/pgxpool"
	"os"
	"time"
	"trainforge.local/api/internal/privacy"
)

func run() error {
	apply := flag.Bool("apply", false, "Apply bounded cleanup; default only reports candidates")
	flag.Parse()
	cfg, err := pgxpool.ParseConfig(os.Getenv("TF_PRIVACY_MAINTENANCE_DATABASE_URL"))
	if err != nil {
		return fmt.Errorf("maintenance configuration unavailable")
	}
	if !privacy.MaintenanceTarget(cfg.ConnConfig, os.Getenv) {
		return fmt.Errorf("maintenance target refused")
	}
	cfg.MaxConns = 2
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	pool, err := pgxpool.NewWithConfig(ctx, cfg)
	if err != nil {
		return fmt.Errorf("maintenance unavailable")
	}
	defer pool.Close()
	result, err := privacy.Maintain(ctx, pool, *apply)
	if err != nil {
		return fmt.Errorf("maintenance failed; no details with credentials")
	}
	return json.NewEncoder(os.Stdout).Encode(result)
}
func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err.Error())
		os.Exit(1)
	}
}
