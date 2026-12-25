package client

import "testing"

// TestArcConfigScript guards arc_config.ps1: the sealers are read whether
// Exchange returns one comma-separated value or a list, Set-ArcConfig always gets the
// identity Default and Get-ArcConfig none, an empty list is sent as a single space, and nothing is written when
// the sealers are not configured.
func TestArcConfigScript(t *testing.T) {
	out := runStub(t, "arc_config.ps1", "arc_config.ps1")
	expectLines(t, out,
		`get joined: {"Name":"default","ArcTrustedSealers":["fabrikam.com","contoso.com"]}`,
		`get list: {"Name":"default","ArcTrustedSealers":["a.example","b.example"]}`,
		`get empty: {"Name":"default","ArcTrustedSealers":[]}`,
		`update: {"Name":"default","ArcTrustedSealers":["fabrikam.com","contoso.com"]}`,
		`clear: {"Name":"default","ArcTrustedSealers":[]}`,
		"calls: Set Default [fabrikam.com|contoso.com]; Set Default [ ]",
		"delete: {}",
	)
}
