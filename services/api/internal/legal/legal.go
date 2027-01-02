// Package legal records which Terms of Use, Privacy Policy and health-data
// consent versions an account accepted. Records are append-only evidence.
package legal

import (
	"context"
	"errors"
	"regexp"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

var (
	ErrInvalid     = errors.New("invalid consent")
	ErrUnavailable = errors.New("consent storage unavailable")
	// ErrHealthConsent refuses to store health data the person did not allow.
	ErrHealthConsent = errors.New("health data permission required")
	versionPattern   = regexp.MustCompile(`^[0-9]{1,3}[.][0-9]{1,3}$`)
	shaPattern       = regexp.MustCompile(`^[a-f0-9]{64}$`)
)

// Consent is one decision as sent by the app and as returned to it.
type Consent struct {
	Document         string    `json:"document" enums:"terms,privacy,health_data"`
	Version          string    `json:"version" example:"1.0"`
	DocumentSHA      *string   `json:"documentSha,omitempty"`
	Decision         string    `json:"decision" enums:"accepted,granted,revoked"`
	AppVersion       string    `json:"appVersion" example:"0.5.1+31"`
	Locale           string    `json:"locale" example:"pt-BR"`
	ClientRecordedAt time.Time `json:"clientRecordedAt"`
	RecordedAt       time.Time `json:"recordedAt,omitempty"`
}

type RecordRequest struct {
	Items []Consent `json:"items"`
}

type Current struct {
	Items []Consent `json:"items"`
}

// Validate rejects malformed or contradictory decisions before any write.
func (c Consent) Validate(now time.Time) error {
	health := c.Document == "health_data"
	switch {
	case c.Document != "terms" && c.Document != "privacy" && !health,
		!versionPattern.MatchString(c.Version),
		health && c.Decision != "granted" && c.Decision != "revoked",
		!health && c.Decision != "accepted",
		health && c.DocumentSHA != nil,
		!health && (c.DocumentSHA == nil || !shaPattern.MatchString(*c.DocumentSHA)),
		len(c.AppVersion) < 1 || len(c.AppVersion) > 32 || strings.ContainsAny(c.AppVersion, "\r\n\t"),
		len(c.Locale) < 2 || len(c.Locale) > 16 || strings.ContainsAny(c.Locale, " \r\n\t"),
		c.ClientRecordedAt.IsZero() || c.ClientRecordedAt.After(now.Add(24*time.Hour)) || c.ClientRecordedAt.Before(now.AddDate(-2, 0, 0)):
		return ErrInvalid
	}
	return nil
}

type Repository interface {
	Record(ctx context.Context, userID string, items []Consent) error
	Current(ctx context.Context, userID string) ([]Consent, error)
}

type Postgres struct{ Pool *pgxpool.Pool }

func (p Postgres) Record(ctx context.Context, userID string, items []Consent) error {
	if p.Pool == nil {
		return ErrUnavailable
	}
	tx, err := p.Pool.Begin(ctx)
	if err != nil {
		return ErrUnavailable
	}
	defer tx.Rollback(ctx)
	// The app repeats a request whose answer was lost: one account at a time,
	// and the same decision is kept once.
	if _, err = tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtextextended('legal_consents:'||$1,0))`, userID); err != nil {
		return ErrUnavailable
	}
	for _, c := range items {
		if _, err = tx.Exec(ctx, `INSERT INTO trainforge_v1.legal_consents(user_id,document,version,document_sha,decision,app_version,locale,client_recorded_at)
SELECT $1::uuid,$2::text,$3::text,$4::text,$5::text,$6::text,$7::text,$8::timestamptz
WHERE NOT EXISTS(SELECT 1 FROM trainforge_v1.legal_consents WHERE user_id=$1::uuid AND document=$2 AND version=$3 AND decision=$5 AND client_recorded_at=$8)`, userID, c.Document, c.Version, c.DocumentSHA, c.Decision, c.AppVersion, c.Locale, c.ClientRecordedAt); err != nil {
			return ErrUnavailable
		}
	}
	if tx.Commit(ctx) != nil {
		return ErrUnavailable
	}
	return nil
}

// inForce keeps the decisions of one account that still count (see Current).
const inForce = `FROM trainforge_v1.legal_consents c WHERE user_id=$1
AND NOT (decision='granted' AND EXISTS(SELECT 1 FROM trainforge_v1.legal_consents r WHERE r.user_id=c.user_id AND r.document=c.document
 AND r.decision='revoked' AND r.id<c.id AND r.client_recorded_at>=c.client_recorded_at))`

// RequireHealth is called inside the transaction that stores a meal, a workout
// or a training configuration. The account row stays locked until that
// transaction ends, and recording a decision needs the same row (foreign key):
// nothing is stored after a withdrawal was confirmed. Reading, exporting and
// deleting never ask for it.
func RequireHealth(ctx context.Context, tx pgx.Tx, userID string) error {
	var id string
	if tx.QueryRow(ctx, `SELECT id::text FROM trainforge_v1.users WHERE id=$1 FOR UPDATE`, userID).Scan(&id) != nil {
		return ErrUnavailable
	}
	var decision string
	err := tx.QueryRow(ctx, `SELECT decision `+inForce+` AND document='health_data' ORDER BY recorded_at DESC, id DESC LIMIT 1`, userID).Scan(&decision)
	if errors.Is(err, pgx.ErrNoRows) || err == nil && decision != "granted" {
		return ErrHealthConsent
	}
	if err != nil {
		return ErrUnavailable
	}
	return nil
}

// Current returns the latest decision per document for the account. A withdrawal
// counts as soon as it arrives; a permission dated before it, or at the same
// instant, and delivered later does not. A withdrawal dated ahead by a wrong phone
// clock therefore holds until that date, at most a day (see Validate): in doubt,
// the withdrawal stands.
func (p Postgres) Current(ctx context.Context, userID string) ([]Consent, error) {
	if p.Pool == nil {
		return nil, ErrUnavailable
	}
	rows, err := p.Pool.Query(ctx, `SELECT DISTINCT ON (document) document,version,document_sha,decision,app_version,locale,client_recorded_at,recorded_at
`+inForce+`
ORDER BY document, recorded_at DESC, id DESC`, userID)
	if err != nil {
		return nil, ErrUnavailable
	}
	defer rows.Close()
	result := []Consent{}
	for rows.Next() {
		var c Consent
		if rows.Scan(&c.Document, &c.Version, &c.DocumentSHA, &c.Decision, &c.AppVersion, &c.Locale, &c.ClientRecordedAt, &c.RecordedAt) != nil {
			return nil, ErrUnavailable
		}
		result = append(result, c)
	}
	if rows.Err() != nil {
		return nil, ErrUnavailable
	}
	return result, nil
}
