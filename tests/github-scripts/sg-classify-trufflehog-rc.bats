#!/usr/bin/env bats
# Unit tests for .github/scripts/sg-classify-trufflehog-rc.sh.

setup() {
	load ../helpers/setup
	common_setup
	# shellcheck source=../../.github/scripts/sg-classify-trufflehog-rc.sh
	source "${REPO_ROOT}/.github/scripts/sg-classify-trufflehog-rc.sh"
}

teardown() {
	common_teardown
}

@test "rc 183 means verified secrets were found and fails the scan" {
	run sg_classify_trufflehog_rc 183
	assert_failure
	assert_output --partial '::error::TruffleHog found verified secret(s).'
	assert_output --partial 'Rotate the exposed credentials immediately'
}

@test "an unexpected non-zero rc fails the scan with the code" {
	run sg_classify_trufflehog_rc 2
	assert_failure
	assert_output '::error::TruffleHog scan failed with exit code 2.'
}

@test "rc 0 passes with a summary line" {
	run sg_classify_trufflehog_rc 0
	assert_success
	assert_output 'TruffleHog found no verified secrets.'
}
