package legal

import (
	"context"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

func TestLegalPostgresRepeatedAndLateDecisions(t *testing.T) {
	dsn := os.Getenv("TF_PRIVACY_TEST_RUNTIME_URL")
	if dsn == "" {
		t.Skip("requires disposable database")
	}
	ctx := context.Background()
	cfg, e := pgxpool.ParseConfig(dsn)
	if e != nil || !strings.HasPrefix(cfg.ConnConfig.Database, "trainforge_v1_privacy_test_") {
		t.Fatal("refusing non-disposable database")
	}
	pool, e := pgxpool.NewWithConfig(ctx, cfg)
	if e != nil {
		t.Fatal(e)
	}
	defer pool.Close()
	var user string
	if e = pool.QueryRow(ctx, `INSERT INTO trainforge_v1.users(id,provider,issuer,subject) VALUES(gen_random_uuid(),'google','https://accounts.google.com','legal-order') RETURNING id::text`).Scan(&user); e != nil {
		t.Fatal(e)
	}
	repo := Postgres{pool}
	// The database clock: a container's may drift from this process's.
	now := func() time.Time {
		var at time.Time
		if e := pool.QueryRow(ctx, `SELECT clock_timestamp()`).Scan(&at); e != nil {
			t.Fatal(e)
		}
		return at.UTC().Truncate(time.Millisecond)
	}
	at := now()
	health := func(decision string, when time.Time) Consent {
		return Consent{Document: "health_data", Version: "1.0", Decision: decision, AppVersion: "0.5.29+59", Locale: "pt-BR", ClientRecordedAt: when}
	}
	granted, revoked := health("granted", at.Add(-time.Hour)), health("revoked", at.Add(-time.Minute))
	current := func() string {
		items, e := repo.Current(ctx, user)
		if e != nil || len(items) != 1 {
			t.Fatal(items, e)
		}
		return items[0].Decision
	}
	if e = repo.Record(ctx, user, []Consent{revoked}); e != nil {
		t.Fatal(e)
	}
	// A permission given before, whose delivery was late or repeated.
	for i := 0; i < 2; i++ {
		if e = repo.Record(ctx, user, []Consent{granted}); e != nil {
			t.Fatal(e)
		}
	}
	if current() != "revoked" {
		t.Fatal("a late permission undid the withdrawal")
	}
	var rows int
	if e = pool.QueryRow(ctx, `SELECT count(*) FROM trainforge_v1.legal_consents WHERE user_id=$1`, user).Scan(&rows); e != nil || rows != 2 {
		t.Fatal("repeated decision stored twice", rows, e)
	}
	// A phone clock ahead of time does not block later decisions.
	if e = repo.Record(ctx, user, []Consent{health("granted", at.Add(20*time.Hour))}); e != nil {
		t.Fatal(e)
	}
	if current() != "granted" {
		t.Fatal("new permission ignored")
	}
	// Both dated by the same clock ahead of time: the phone's order decides.
	if e = repo.Record(ctx, user, []Consent{health("revoked", at.Add(22*time.Hour))}); e != nil {
		t.Fatal(e)
	}
	for _, when := range []time.Duration{21 * time.Hour, 22 * time.Hour} {
		if e = repo.Record(ctx, user, []Consent{health("granted", at.Add(when))}); e != nil {
			t.Fatal(e)
		}
		if current() != "revoked" {
			t.Fatal("a late permission from a clock ahead undid the withdrawal", when)
		}
	}
	// In doubt the withdrawal stands: a permission counts once dated after it.
	if e = repo.Record(ctx, user, []Consent{health("granted", now())}); e != nil {
		t.Fatal(e)
	}
	if current() != "revoked" {
		t.Fatal("a permission dated before the withdrawal undid it")
	}
	if e = repo.Record(ctx, user, []Consent{health("granted", at.Add(23*time.Hour))}); e != nil {
		t.Fatal(e)
	}
	if current() != "granted" {
		t.Fatal("a later permission was ignored")
	}
	time.Sleep(5 * time.Millisecond)
	if e = repo.Record(ctx, user, []Consent{health("revoked", now())}); e != nil {
		t.Fatal(e)
	}
	if current() != "revoked" {
		t.Fatal("a clock ahead of time locked the permission")
	}
}
