#!/usr/bin/env bats
# Unit tests for .github/scripts/sg-resolve-config.sh.
# shellcheck disable=SC2030,SC2031

setup() {
	load ../helpers/setup
	common_setup
	# shellcheck source=../../.github/scripts/sg-resolve-config.sh
	source "${REPO_ROOT}/.github/scripts/sg-resolve-config.sh"
	export WORKFLOW_REPO='garretpatten/consumer'
	export WORKFLOW_SHA='0123456789abcdef0123456789abcdef01234567'
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
	cd "${SANDBOX}"
}

teardown() {
	common_teardown
}

@test "a consumer config file wins and curl is never invoked" {
	printf 'consumer-owned\n' >.truffleignore
	run sg_resolve_config '.truffleignore'
	assert_success
	assert_output "Using consumer .truffleignore."
	assert_equal "$(stub_calls)" ""
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "path=.truffleignore"
}

@test "a missing consumer file is fetched from the pinned workflow SHA" {
	export CURL_STUB_BODY='default ignore list'
	run sg_resolve_config '.truffleignore'
	assert_success
	assert_output \
		"Fetched default .truffleignore from ${WORKFLOW_REPO}@${WORKFLOW_SHA}."
	assert_equal "$(cat .truffleignore)" "default ignore list"
	assert_stub_call \
		'^curl -fsSL https://raw\.githubusercontent\.com/garretpatten/consumer/0123456789abcdef0123456789abcdef01234567/\.truffleignore -o '
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "path=.truffleignore"
}

@test "a failing SHA fetch falls back to master with a notice" {
	export CURL_STUB_BODY='fallback ignore list'
	export CURL_STUB_FAIL_REGEX='/0123456789abcdef0123456789abcdef01234567/'
	run sg_resolve_config '.truffleignore'
	assert_success
	assert_output --partial '::notice::Fetched default .truffleignore from' \
		'garretpatten/security-guardrails@master'
	assert_equal "$(cat .truffleignore)" "fallback ignore list"
	assert_stub_call \
		'^curl -fsSL https://raw\.githubusercontent\.com/garretpatten/security-guardrails/master/\.truffleignore -o '
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "path=.truffleignore"
}

@test "both fetches failing fails loudly with ::error::" {
	export CURL_STUB_MODE='fail'
	run sg_resolve_config '.truffleignore'
	assert_failure
	assert_output --partial \
		'::error::No .truffleignore in the consumer repository'
	assert_file_not_exists .truffleignore
}

@test "nested config paths create their parent directory" {
	export CURL_STUB_BODY='allow: []'
	run sg_resolve_config '.github/dependency-review-config.yml'
	assert_success
	assert_file_exists '.github/dependency-review-config.yml'
	assert_equal "$(cat .github/dependency-review-config.yml)" "allow: []"
	assert_equal "$(cat "${GITHUB_OUTPUT}")" \
		"path=.github/dependency-review-config.yml"
}
