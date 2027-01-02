package nutrition

import (
	"encoding/json"
	"errors"
	"net/http/httptest"
	"testing"
	"time"

	"trainforge.local/api/internal/legal"
)

// Without permission nothing about health is stored, by any route; deleting
// and reading keep working, and no write lands after a confirmed withdrawal.
func TestHealthConsentPostgresGuardsWritesAndKeepsDeletes(t *testing.T) {
	ctx, _, runtime := mealPools(t)
	_, p := mealLogin(t, ctx, runtime, "health-guard")
	store, consents := NutritionStore{runtime}, legal.Postgres{Pool: runtime}
	decide := func(decision string, at time.Time) {
		t.Helper()
		if e := consents.Record(ctx, p.User.ID, []legal.Consent{{Document: "health_data", Version: "1.0", Decision: decision,
			AppVersion: "0.5.30+60", Locale: "pt-BR", ClientRecordedAt: at}}); e != nil {
			t.Fatal(e)
		}
	}
	food := mealFood(t, ctx, store, p)
	command := mealCommand(food)
	entry, _ := json.Marshal(command.Items[0])
	raw, _, e := store.Mutate(ctx, p, "create-entry", "", newID(), entry)
	if e != nil {
		t.Fatal(e)
	}
	var saved Entry
	if json.Unmarshal(raw, &saved) != nil {
		t.Fatal("entry")
	}
	meal, e := (MealStore{store}).CreateMeal(ctx, p, command, newID())
	if e != nil {
		t.Fatal(e)
	}
	base := time.Now().UTC()
	decide("revoked", base)

	own, _ := json.Marshal(OwnFoodInput{Name: "Refused", Basis: Basis{ptr("100"), ptr("g")}, Nutrients: []OwnNutrient{}})
	if _, _, e = store.Mutate(ctx, p, "own-food", "", newID(), own); !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("own food", e)
	}
	if _, _, e = store.Mutate(ctx, p, "create-entry", "", newID(), entry); !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("entry", e)
	}
	if _, e = (MealStore{store}).CreateMeal(ctx, p, command, newID()); !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("meal", e)
	}
	edit := EditMealCommand{Revision: meal.Meal.Revision, Title: "x", OccurredAt: command.OccurredAt, Timezone: "UTC", Reviewed: true}
	if _, e = (MealStore{store}).ChangeMeal(ctx, p, meal.Meal.ID, newID(), &edit, nil); !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("meal edit", e)
	}
	create := syncOp("entry.create", newID(), command.Items[0])
	if _, e = store.SyncPush(ctx, p, SyncPush{SyncContract, []SyncOperation{create}}); !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("sync", e)
	}
	response := httptest.NewRecorder()
	entryFailure(response, httptest.NewRequest("POST", "/api/v1/me/nutrition/sync", nil), e)
	if response.Code != 403 || !json.Valid(response.Body.Bytes()) {
		t.Fatal("status", response.Code)
	}

	// Reading and deleting stay open.
	if _, e = store.SyncChanges(ctx, p, "", 10); e != nil {
		t.Fatal("read", e)
	}
	remove := syncOp("entry.delete", saved.ID, EntryInput{Revision: saved.Calculation.Revision})
	remove.RemoteID = saved.ID
	out, e := store.SyncPush(ctx, p, SyncPush{SyncContract, []SyncOperation{remove}})
	if e != nil || out.Results[0].Status != "confirmed" {
		t.Fatal("delete by synchronization", e, out)
	}
	if _, e = (MealStore{store}).ChangeMeal(ctx, p, meal.Meal.ID, newID(), nil, &DeleteMealCommand{Revision: meal.Meal.Revision, Reviewed: true}); e != nil {
		t.Fatal("delete meal", e)
	}

	// The refused operation is accepted once the person allows it again.
	decide("granted", base.Add(time.Second))
	if out, e = store.SyncPush(ctx, p, SyncPush{SyncContract, []SyncOperation{create}}); e != nil || out.Results[0].Status != "confirmed" {
		t.Fatal("after a new permission", e, out)
	}

	// A withdrawal being confirmed: the write waits for it and is refused.
	tx, e := runtime.Begin(ctx)
	if e != nil {
		t.Fatal(e)
	}
	defer tx.Rollback(ctx)
	if _, e = tx.Exec(ctx, `INSERT INTO trainforge_v1.legal_consents(user_id,document,version,decision,app_version,locale,client_recorded_at)
VALUES($1,'health_data','1.0','revoked','0.5.30+60','pt-BR',$2)`, p.User.ID, base.Add(2*time.Second)); e != nil {
		t.Fatal(e)
	}
	done := make(chan error, 1)
	go func() {
		_, _, e := store.Mutate(ctx, p, "create-entry", "", newID(), entry)
		done <- e
	}()
	select {
	case e = <-done:
		t.Fatal("the write did not wait for the withdrawal", e)
	case <-time.After(300 * time.Millisecond):
	}
	if e = tx.Commit(ctx); e != nil {
		t.Fatal(e)
	}
	if e = <-done; !errors.Is(e, legal.ErrHealthConsent) {
		t.Fatal("stored after a confirmed withdrawal", e)
	}
}
