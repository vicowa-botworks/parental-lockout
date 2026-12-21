package config

import (
	"encoding/json"
	"strings"
	"testing"
)

// The legacy accept-and-drop shim on Profile.UnmarshalJSON is the fail-open answer to "a daemon
// that cannot read its config enforces nothing": a document written before #582 still carries a
// "timezone" key, and the shim accepts and drops it so the daemon keeps enforcing while the key
// ages out of the file. Nothing else in the tree pins that behaviour -- before this test the only
// probe on record was the reviewer's scratch test during PR #585's review -- so dropping the shim
// in a refactor would have made every pre-#582 document fail the strict decoder with no test going
// red. This is that pin: the key is accepted, the document loads with its rules intact, the key is
// not re-encoded, and the strict decoder still refuses a typo'd sibling.
func TestTheLegacyTimezoneKeyIsAcceptedAndDropped(t *testing.T) {
	legacy := `{
		"version": 1,
		"admin": {"username": "parent"},
		"profiles": [
			{
				"id": "school",
				"name": "school nights",
				"timezone": "America/New_York",
				"rules": [
					{"id": "night", "days": ["mon", "tue", "wed", "thu", "fri"], "start": "21:00", "end": "06:00"}
				]
			}
		]
	}`

	t.Run("the legacy document loads", func(t *testing.T) {
		path := t.TempDir() + "/config.json"
		write(t, path, legacy)
		c, err := Load(path)
		if err != nil {
			t.Fatalf("Load refused the pre-#582 document: %v", err)
		}
		if len(c.Profiles) != 1 {
			t.Fatalf("loaded %d profiles, want 1", len(c.Profiles))
		}
		if got := c.Profiles[0].Name; got != "school nights" {
			t.Errorf("name = %q, want the document's", got)
		}
		if len(c.Profiles[0].Rules) != 1 {
			t.Errorf("loaded %d rules, want the document's one", len(c.Profiles[0].Rules))
		}
	})

	t.Run("the dropped key is not re-encoded", func(t *testing.T) {
		path := t.TempDir() + "/config.json"
		write(t, path, legacy)
		c, err := Load(path)
		if err != nil {
			t.Fatalf("Load refused the pre-#582 document: %v", err)
		}
		out, err := json.Marshal(c)
		if err != nil {
			t.Fatalf("marshal: %v", err)
		}
		if strings.Contains(string(out), "timezone") {
			t.Errorf("the re-encoded document still carries a timezone key: %s", out)
		}
	})

	t.Run("a typo'd sibling is still refused", func(t *testing.T) {
		typo := strings.Replace(legacy, `"timezone"`, `"timezno"`, 1)
		path := t.TempDir() + "/config.json"
		write(t, path, typo)
		_, err := Load(path)
		if err == nil {
			t.Fatal("Load accepted a document with an unknown field")
		}
		for _, want := range []string{"unknown field", "timezno"} {
			if !strings.Contains(err.Error(), want) {
				t.Errorf("error = %q, want it to contain %q", err.Error(), want)
			}
		}
	})
}
