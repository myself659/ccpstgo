// Package validate holds input-validation helpers used by handlers before
// data reaches a service or the database.
package validate

import "regexp"

var emailRe = regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`)

func Email(s string) bool {
	return s != "" && emailRe.MatchString(s)
}

func NonEmpty(s string) bool {
	return s != ""
}
