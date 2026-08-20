package buildinfo

import (
	"strings"
	"testing"
)

func TestStringIncludesStampedValues(t *testing.T) {
	got := String()
	for _, want := range []string{"version=" + Version, "commit=" + Commit, "features="} {
		if !strings.Contains(got, want) {
			t.Errorf("String() = %q, missing %q", got, want)
		}
	}
}

func TestFeaturesSortedAndQueryable(t *testing.T) {
	t.Cleanup(func() {
		mu.Lock()
		features = nil
		mu.Unlock()
	})

	AddFeature("zeta")
	AddFeature("alpha")

	got := Features()
	if len(got) != 2 || got[0] != "alpha" || got[1] != "zeta" {
		t.Fatalf("Features() = %v, want [alpha zeta]", got)
	}
	if !Has("zeta") {
		t.Error("Has(zeta) = false, want true")
	}
	if Has("absent") {
		t.Error("Has(absent) = true, want false")
	}
}

// Features must not alias the internal slice, or a caller could corrupt it.
func TestFeaturesReturnsCopy(t *testing.T) {
	t.Cleanup(func() {
		mu.Lock()
		features = nil
		mu.Unlock()
	})

	AddFeature("real")
	Features()[0] = "tampered"

	if !Has("real") {
		t.Error("Features() aliased the internal slice")
	}
}
