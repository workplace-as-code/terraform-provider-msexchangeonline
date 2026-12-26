package resources

import "testing"

// TestAuthenticationPolicySpec checks the Exchange Online authentication
// policy: a named object with one boolean per Allow* switch of
// Set-AuthenticationPolicy. The Block* switches are on-premises only, and
// AllowLegacyExchangeTokens applies to the whole organization (identity
// LegacyExchangeTokens), not to a policy.
func TestAuthenticationPolicySpec(t *testing.T) {
	spec, ok := findSpec("authentication_policy")
	if !ok {
		t.Fatal("no spec for authentication_policy")
	}
	if spec.singleton || spec.noun != "AuthenticationPolicy" {
		t.Error("authentication_policy is a named AuthenticationPolicy object")
	}
	want := map[string]string{
		"allow_basic_auth_active_sync":            "AllowBasicAuthActiveSync",
		"allow_basic_auth_autodiscover":           "AllowBasicAuthAutodiscover",
		"allow_basic_auth_imap":                   "AllowBasicAuthImap",
		"allow_basic_auth_mapi":                   "AllowBasicAuthMapi",
		"allow_basic_auth_offline_address_book":   "AllowBasicAuthOfflineAddressBook",
		"allow_basic_auth_outlook_service":        "AllowBasicAuthOutlookService",
		"allow_basic_auth_pop":                    "AllowBasicAuthPop",
		"allow_basic_auth_powershell":             "AllowBasicAuthPowershell",
		"allow_basic_auth_reporting_web_services": "AllowBasicAuthReportingWebServices",
		"allow_basic_auth_rpc":                    "AllowBasicAuthRpc",
		"allow_basic_auth_smtp":                   "AllowBasicAuthSmtp",
		"allow_basic_auth_web_services":           "AllowBasicAuthWebServices",
	}
	have := map[string]field{}
	for _, f := range spec.fields {
		have[f.name] = f
	}
	for name, param := range want {
		f, ok := have[name]
		if !ok {
			t.Errorf("missing attribute %s", name)
			continue
		}
		if f.param != param || f.kind != boolField {
			t.Errorf("%s maps to %s (kind %v), want boolean %s", name, f.param, f.kind, param)
		}
	}
	if len(spec.fields) != len(want) {
		t.Errorf("%d attributes, want %d", len(spec.fields), len(want))
	}
}
