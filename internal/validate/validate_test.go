package validate

import "testing"

func TestEmail(t *testing.T) {
	tests := []struct {
		name string
		in   string
		want bool
	}{
		{"valid email", "a@b.com", true},
		{"missing @", "not-an-email", false},
		{"empty string", "", false},
		{"missing domain", "a@", false},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := Email(tt.in); got != tt.want {
				t.Errorf("Email(%q) = %v, want %v", tt.in, got, tt.want)
			}
		})
	}
}
