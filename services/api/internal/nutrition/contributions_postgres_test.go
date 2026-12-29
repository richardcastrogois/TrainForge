package nutrition

import (
	"bytes"
	"errors"
	"image"
	"image/png"
	"testing"
	"trainforge.local/api/internal/auth"
	"trainforge.local/api/internal/privacy"
)

func TestFoodContributionPostgresConsentOwnershipMediaWithdrawalAndErasure(t *testing.T) {
	ctx, writer, runtime := mealPools(t)
	_, p := mealLogin(t, ctx, runtime, "contribution-owner")
	_, other := mealLogin(t, ctx, runtime, "contribution-other")
	store := NutritionStore{runtime}
	in := contributionFixture()
	created, e := store.CreateContribution(ctx, p, in)
	if e != nil || created.Status != "submitted" {
		t.Fatal("contribution", e)
	}
	replay, e := store.CreateContribution(ctx, p, in)
	if e != nil || replay.ID != created.ID {
		t.Fatal("contribution duplicate", e)
	}
	changed := in
	changed.Food.Name = "changed"
	if _, e = store.CreateContribution(ctx, p, changed); !errors.Is(e, ErrEntryConflict) {
		t.Fatal("changed contribution replay")
	}
	if _, e = store.Contribution(ctx, other, created.ID); !errors.Is(e, ErrFoodMissing) {
		t.Fatal("other user's submission visible")
	}
	var picture bytes.Buffer
	_ = png.Encode(&picture, image.NewRGBA(image.Rect(0, 0, 2, 2)))
	withImage, e := store.AttachContributionMedia(ctx, p, created.ID, picture.Bytes(), "image/png")
	if e != nil || len(withImage.Media) != 1 {
		t.Fatal("optional image", e)
	}
	if _, e = store.ContributionMedia(ctx, other, created.ID, withImage.Media[0].ID); !errors.Is(e, ErrFoodMissing) {
		t.Fatal("private photo exposed")
	}
	if repeated, e := store.AttachContributionMedia(ctx, p, created.ID, picture.Bytes(), "image/png"); e != nil || len(repeated.Media) != 1 {
		t.Fatal("duplicate image", e)
	}
	export, e := (privacy.Postgres{Pool: runtime}).Export(ctx, p, privacy.ExportFilter{Section: "foodContributions", Limit: 10})
	if e != nil || len(export.Items) != 1 {
		t.Fatal("contribution export", e)
	}
	withdrawn, e := store.WithdrawContribution(ctx, p, created.ID)
	if e != nil || withdrawn.Status != "withdrawn" || len(withdrawn.Media) != 0 {
		t.Fatal("withdrawal", e)
	}
	if _, e = store.AttachContributionMedia(ctx, p, created.ID, picture.Bytes(), "image/png"); !errors.Is(e, ErrEntryConflict) {
		t.Fatal("withdrawn contribution changed")
	}
	in.OperationID = newID()
	second, e := store.CreateContribution(ctx, p, in)
	if e != nil {
		t.Fatal(e)
	}
	beforeImage, e := ReviewFoodContribution(ctx, writer, second.ID)
	if e != nil {
		t.Fatal("maintainer review", e)
	}
	if _, e = store.AttachContributionMedia(ctx, p, second.ID, picture.Bytes(), "image/png"); e != nil {
		t.Fatal(e)
	}
	if _, e = DecideFoodContribution(ctx, writer, second.ID, "approved", beforeImage.Fingerprint, "label checked"); !errors.Is(e, ErrEntryConflict) {
		t.Fatal("review approved changed evidence")
	}
	review, e := ReviewFoodContribution(ctx, writer, second.ID)
	if e != nil {
		t.Fatal(e)
	}
	if _, e = DecideFoodContribution(ctx, runtime, second.ID, "approved", review.Fingerprint, "label checked"); e == nil {
		t.Fatal("runtime moderation privilege")
	}
	approved, e := DecideFoodContribution(ctx, writer, second.ID, "approved", review.Fingerprint, "label and quantities checked; no clinical approval")
	if e != nil || approved.Contribution.Status != "approved" {
		t.Fatal("explicit maintainer decision", e)
	}
	if _, e = store.WithdrawContribution(ctx, p, second.ID); !errors.Is(e, ErrEntryConflict) {
		t.Fatal("approved publication silently withdrawn")
	}
	var public bytes.Buffer
	if e = ExportApprovedContributions(ctx, writer, &public); e != nil {
		t.Fatal("approved export", e)
	}
	if bytes.Contains(public.Bytes(), []byte(p.User.ID)) || bytes.Contains(public.Bytes(), []byte(in.OperationID)) || bytes.Contains(public.Bytes(), []byte("user_id")) {
		t.Fatal("author identity leaked in public export")
	}
	service := privacy.Service{Repository: privacy.Postgres{Pool: runtime}}
	intent, e := service.Intent(ctx, p, privacy.Confirmation)
	if e != nil {
		t.Fatal("privacy inventory", e)
	}
	if _, e = service.Delete(ctx, p, privacy.DeleteRequest{Confirmation: privacy.Confirmation, Challenge: intent.Challenge}); e != nil {
		t.Fatal("erase contribution", e)
	}
	for _, table := range []string{"food_contributions", "food_contribution_media"} {
		var count int
		if writer.QueryRow(ctx, "SELECT count(*) FROM trainforge_v1."+table+" WHERE user_id=$1", p.User.ID).Scan(&count) != nil || count != 0 {
			t.Fatal("contribution survived erasure", table)
		}
	}
}

// One account cannot fill the shared database: limits hold per account and never
// touch what was already saved or another person's submissions.
func TestFoodContributionPostgresQuotaPerAccount(t *testing.T) {
	ctx, writer, runtime := mealPools(t)
	_, p := mealLogin(t, ctx, runtime, "quota-owner")
	_, other := mealLogin(t, ctx, runtime, "quota-other")
	store := NutritionStore{runtime}
	submit := func(who auth.Principal) (ContributionInput, Contribution, error) {
		in := contributionFixture()
		in.OperationID = newID()
		c, e := store.CreateContribution(ctx, who, in)
		return in, c, e
	}
	first, saved, e := submit(p)
	if e != nil {
		t.Fatal(e)
	}
	for i := 1; i < 19; i++ {
		if _, _, e = submit(p); e != nil {
			t.Fatal("below the limit", i, e)
		}
	}
	results := make(chan error, 2)
	for i := 0; i < 2; i++ {
		go func() { _, _, e := submit(p); results <- e }()
	}
	a, b := <-results, <-results
	if (a == nil) == (b == nil) || !(errors.Is(a, ErrEntryConflict) || errors.Is(b, ErrEntryConflict)) {
		t.Fatal("two at once passed the limit", a, b)
	}
	if again, e := store.CreateContribution(ctx, p, first); e != nil || again.ID != saved.ID {
		t.Fatal("repeating a saved submission must work at the limit", e)
	}
	if _, _, e = submit(other); e != nil {
		t.Fatal("another account was limited", e)
	}
	// Photos already kept count whatever the review status.
	if _, e = writer.Exec(ctx, `INSERT INTO trainforge_v1.food_contribution_media(id,contribution_id,user_id,sha256,media_type,content,width,height)
SELECT gen_random_uuid(),c.id,c.user_id,sha256(c.id::text::bytea),'image/jpeg',decode(repeat('00',4194304),'hex'),1,1
FROM (SELECT id,user_id FROM trainforge_v1.food_contributions WHERE user_id=$1 AND id<>$2 ORDER BY id LIMIT 10) c`, p.User.ID, saved.ID); e != nil {
		t.Fatal(e)
	}
	var picture bytes.Buffer
	_ = png.Encode(&picture, image.NewRGBA(image.Rect(0, 0, 2, 2)))
	if _, e = store.AttachContributionMedia(ctx, p, saved.ID, picture.Bytes(), "image/png"); !errors.Is(e, ErrEntryConflict) {
		t.Fatal("photo above the account storage accepted", e)
	}
}
