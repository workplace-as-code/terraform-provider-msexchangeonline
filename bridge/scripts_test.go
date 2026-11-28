package bridge

import (
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// ifElseEmptyRe matches `Key = if (...) { ... } else { @() }`. PowerShell
// unrolls the output of the if statement: an empty list becomes $null and a
// one-item list a single value, so the JSON has null, "a" or ["a","b"]
// instead of an array.
var ifElseEmptyRe = regexp.MustCompile(`=\s*if\s*\(.*\}\s*else\s*\{\s*@\(\)\s*\}`)

// TestScriptListsAreArrays keeps the lists of the scripts' JSON output arrays:
// write `Key = @(if (...) { ... })`, which is always an array.
func TestScriptListsAreArrays(t *testing.T) {
	files, err := filepath.Glob("scripts/*.ps1")
	if err != nil || len(files) == 0 {
		t.Fatalf("no bridge scripts found: %v", err)
	}
	for _, f := range files {
		data, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		for i, line := range strings.Split(string(data), "\n") {
			if !strings.HasPrefix(strings.TrimSpace(line), "#") && ifElseEmptyRe.MatchString(line) {
				t.Errorf("%s:%d: write Key = @(if (...) { ... }): with else { @() } an empty list is null in JSON",
					f, i+1)
			}
		}
	}
}

// retryBlockRe matches Invoke-BridgeRetry and its block, when the block has no
// nested braces.
var retryBlockRe = regexp.MustCompile(`Invoke-BridgeRetry((?: -[A-Za-z]+)*) \{([^{}]*)\}`)

// creationRe matches the Exchange cmdlets that create an object.
var creationRe = regexp.MustCompile(`\b(?:New|Add)-(?:[A-Z][A-Za-z]+|\$[A-Za-z]+)`)

// TestCreationsAreNotResent: a creation sent again after a lost answer fails
// on the object the first attempt created. Invoke-BridgeRetry -Create only
// retries the errors that say the request was not processed.
func TestCreationsAreNotResent(t *testing.T) {
	files, err := filepath.Glob("scripts/*.ps1")
	if err != nil || len(files) == 0 {
		t.Fatalf("no bridge scripts found: %v", err)
	}
	for _, f := range files {
		data, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		for _, m := range retryBlockRe.FindAllStringSubmatch(string(data), -1) {
			if c := creationRe.FindString(m[2]); c != "" && !strings.Contains(m[1], "-Create") {
				t.Errorf("%s: %s runs in Invoke-BridgeRetry without -Create", f, c)
			}
		}
	}
}

// writeCallRe matches the Exchange cmdlets that change something.
var writeCallRe = regexp.MustCompile(`\b(?:New|Set)-[A-Z]`)

// TestParametersAreCheckedOnWritesOnly: Assert-BridgeParameters runs
// Get-Command on a cmdlet that a read-only app may not hold (for example
// New-AntiPhishPolicy). A Get must never call it: it runs inside the Create and
// Update branches, before any change on the tenant.
func TestParametersAreCheckedOnWritesOnly(t *testing.T) {
	files, err := filepath.Glob("scripts/*.ps1")
	if err != nil || len(files) == 0 {
		t.Fatalf("no bridge scripts found: %v", err)
	}
	const call = "Assert-BridgeParameters"
	for _, f := range files {
		if filepath.Base(f) == "common.ps1" {
			continue
		}
		data, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		text := string(data)
		first := strings.Index(text, call)
		if first < 0 {
			continue
		}
		sw := strings.Index(text, "switch ($Action) {")
		if sw < 0 || first < sw {
			t.Errorf("%s: %s runs before switch ($Action) { and so on every Get; call it in Create and Update",
				f, call)
		}
	}

	data, err := os.ReadFile("scripts/anti_phish_policy.ps1")
	if err != nil {
		t.Fatal(err)
	}
	text := string(data)
	create := strings.Index(text, `"Create" {`)
	update := strings.Index(text, `"Update" {`)
	del := strings.Index(text, `"Delete" {`)
	if create < 0 || update < create || del < update {
		t.Fatal(`anti_phish_policy.ps1: branches "Create", "Update", "Delete" not found in this order`)
	}
	const want = call + " -Splat $policySplat"
	for name, body := range map[string]string{"Create": text[create:update], "Update": text[update:del]} {
		c := strings.Index(body, want)
		if c < 0 {
			t.Errorf("anti_phish_policy.ps1: the %s branch does not call %q", name, want)
			continue
		}
		if w := writeCallRe.FindStringIndex(body); w != nil && w[0] < c {
			t.Errorf("anti_phish_policy.ps1: the %s branch changes the tenant before %s", name, call)
		}
	}
}
