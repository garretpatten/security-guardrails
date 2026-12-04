#!/usr/bin/env bash
# Changed-file discovery for the security-guardrails reusable workflow.
# Sourced by workflow steps via SG_SCRIPTS; not a standalone script.
#
# sg_changed_files writes the PR diff (BASE_SHA...HEAD, ACMRT filters)
# to a NUL-delimited file under RUNNER_TEMP and emits has_changes to
# GITHUB_OUTPUT. The NUL delimiters are deliberate: filenames
# containing spaces or literal newlines survive the round trip, which
# newline-delimited lists cannot guarantee.
# sg_load_changed_files reads that file back into the changed_files
# array for scanner steps later in the same job, so the diff is
# computed once per job instead of once per step.
set -euo pipefail

sg_changed_files_path() {
	printf '%s\n' "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/changed-files.z"
}

sg_changed_files() {
	local diff_file
	diff_file="$(sg_changed_files_path)"
	git diff --name-only --diff-filter=ACMRT -z \
		"${BASE_SHA:?}...HEAD" >"${diff_file}"
	mapfile -d '' -t changed_files <"${diff_file}"
	if [[ "${#changed_files[@]}" -eq 0 ]]; then
		echo "has_changes=false" >>"${GITHUB_OUTPUT:?}"
		echo '::notice::No changed files to scan.'
	else
		echo "has_changes=true" >>"${GITHUB_OUTPUT:?}"
		echo "Scanning ${#changed_files[@]} changed file(s)."
	fi
}

sg_load_changed_files() {
	local diff_file
	diff_file="$(sg_changed_files_path)"
	mapfile -d '' -t changed_files <"${diff_file}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	echo 'sg-changed-files.sh is a sourced workflow helper, not a' \
		'standalone script. Source it from a workflow step and call' \
		'sg_changed_files or sg_load_changed_files.' >&2
	exit 2
fi
