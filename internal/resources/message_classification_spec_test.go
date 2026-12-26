package resources

import "testing"

// TestMessageClassificationSpec checks the Exchange Online message
// classification: a named object with the parameters New- and
// Set-MessageClassification share. Locale (a localized version, New- only) and
// ClassificationID (set at creation) are not managed.
func TestMessageClassificationSpec(t *testing.T) {
	spec, ok := findSpec("message_classification")
	if !ok {
		t.Fatal("no spec for message_classification")
	}
	if spec.singleton || spec.noun != "MessageClassification" {
		t.Error("message_classification is a named MessageClassification object")
	}
	want := map[string]struct {
		param string
		kind  fieldKind
	}{
		"display_name":                  {"DisplayName", stringField},
		"sender_description":            {"SenderDescription", stringField},
		"recipient_description":         {"RecipientDescription", stringField},
		"display_precedence":            {"DisplayPrecedence", enumField},
		"permission_menu_visible":       {"PermissionMenuVisible", boolField},
		"retain_classification_enabled": {"RetainClassificationEnabled", boolField},
	}
	have := map[string]field{}
	for _, f := range spec.fields {
		have[f.name] = f
	}
	for name, w := range want {
		f, ok := have[name]
		if !ok {
			t.Errorf("missing attribute %s", name)
			continue
		}
		if f.param != w.param || f.kind != w.kind {
			t.Errorf("%s maps to %s (kind %v), want %s (kind %v)", name, f.param, f.kind, w.param, w.kind)
		}
	}
	if len(spec.fields) != len(want) {
		t.Errorf("%d attributes, want %d", len(spec.fields), len(want))
	}
	if f := have["display_precedence"]; len(f.values) != 9 {
		t.Errorf("display_precedence has %d values, want the 9 of ClassificationDisplayPrecedenceLevel", len(f.values))
	}
}
