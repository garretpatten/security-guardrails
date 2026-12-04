#!/usr/bin/env bats
# Unit tests for .github/scripts/sg-resolve-base.sh.
# shellcheck disable=SC2030,SC2031

setup() {
	load ../helpers/setup
	common_setup
	# shellcheck source=../../.github/scripts/sg-resolve-base.sh
	source "${REPO_ROOT}/.github/scripts/sg-resolve-base.sh"
}

teardown() {
	common_teardown
}

@test "sg_require_pull_request fails loudly on non-PR events" {
	export EVENT_NAME='push'
	run sg_require_pull_request
	assert_failure
	assert_output --partial '::error::'
	assert_output --partial 'requires a pull_request event'
	assert_output --partial "(got 'push')"
}

@test "sg_require_pull_request passes on pull_request events" {
	export EVENT_NAME='pull_request'
	run sg_require_pull_request
	assert_success
	assert_output ""
}

@test "sg_resolve_base emits base_sha for a valid PR_BASE_SHA" {
	init_git_repo "${SANDBOX}/repo" main origin
	cd "${SANDBOX}/repo"
	local first
	first="$(git rev-parse HEAD~1)"
	export PR_BASE_SHA="${first}"
	export BASE_REF='main'
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
	run sg_resolve_base
	assert_success
	assert_output "Diff base resolved to ${first}"
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "base_sha=${first}"
}

@test "sg_resolve_base falls back to origin/BASE_REF when PR_BASE_SHA is empty" {
	init_git_repo "${SANDBOX}/repo" main origin
	cd "${SANDBOX}/repo"
	local remote_main
	remote_main="$(git rev-parse origin/main)"
	export PR_BASE_SHA=''
	export BASE_REF='main'
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
	run sg_resolve_base
	assert_success
	assert_output "Diff base resolved to ${remote_main}"
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "base_sha=${remote_main}"
}

@test "sg_resolve_base falls back to origin/BASE_REF for an unknown PR_BASE_SHA" {
	init_git_repo "${SANDBOX}/repo" main origin
	cd "${SANDBOX}/repo"
	local remote_main
	remote_main="$(git rev-parse origin/main)"
	export PR_BASE_SHA='0000000000000000000000000000000000000000'
	export BASE_REF='main'
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
	run sg_resolve_base
	assert_success
	assert_output "Diff base resolved to ${remote_main}"
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "base_sha=${remote_main}"
}

@test "sg_resolve_base fails loudly when no base resolves" {
	init_git_repo "${SANDBOX}/repo" main origin
	cd "${SANDBOX}/repo"
	export PR_BASE_SHA='0000000000000000000000000000000000000000'
	export BASE_REF='no-such-branch'
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
	run sg_resolve_base
	assert_failure
	assert_output --partial \
		'::error::Unable to resolve the pull request diff base'
	assert_output --partial "then 'origin/no-such-branch'"
}
