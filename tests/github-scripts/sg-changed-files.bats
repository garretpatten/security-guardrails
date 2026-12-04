#!/usr/bin/env bats
# Unit tests for .github/scripts/sg-changed-files.sh.
# shellcheck disable=SC2030,SC2031

setup() {
	load ../helpers/setup
	common_setup
	# shellcheck source=../../.github/scripts/sg-changed-files.sh
	source "${REPO_ROOT}/.github/scripts/sg-changed-files.sh"
	init_git_repo "${SANDBOX}/repo" main
	cd "${SANDBOX}/repo"
	export RUNNER_TEMP="${SANDBOX}/runner-tmp"
	mkdir -p "${RUNNER_TEMP}"
	export GITHUB_OUTPUT="${SANDBOX}/github-output"
}

teardown() {
	common_teardown
}

@test "sg_changed_files emits has_changes=true and writes the diff file" {
	commit_weird_files "${SANDBOX}/repo"
	local base
	base="$(git rev-parse HEAD~1)"
	export BASE_SHA="${base}"
	run sg_changed_files
	assert_success
	assert_output "Scanning 2 changed file(s)."
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "has_changes=true"
	assert_file_exists "${RUNNER_TEMP}/changed-files.z"
}

@test "sg_changed_files emits has_changes=false when the diff is empty" {
	local head
	head="$(git rev-parse HEAD)"
	export BASE_SHA="${head}"
	run sg_changed_files
	assert_success
	assert_output "::notice::No changed files to scan."
	assert_equal "$(cat "${GITHUB_OUTPUT}")" "has_changes=false"
}

@test "filenames with spaces and literal newlines survive write then load" {
	commit_weird_files "${SANDBOX}/repo"
	local base
	base="$(git rev-parse HEAD~1)"
	export BASE_SHA="${base}"
	sg_changed_files
	sg_load_changed_files
	assert_equal "${#changed_files[@]}" "2"
	assert_equal "${changed_files[0]}" "file with spaces.txt"
	assert_equal "${changed_files[1]}" $'new\nline.txt'
}

@test "sg_load_changed_files fails loudly when no diff file was written" {
	rm -f "${RUNNER_TEMP}/changed-files.z"
	run sg_load_changed_files
	assert_failure
}
