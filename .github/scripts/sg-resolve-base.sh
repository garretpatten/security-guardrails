#!/usr/bin/env bash
# Preflight helpers for the security-guardrails reusable workflow.
# Sourced by workflow steps via SG_SCRIPTS; not a standalone script.
#
# sg_require_pull_request enforces the documented caller contract:
# only pull_request events are supported, and anything else fails
# loudly with ::error:: instead of silently passing.
# sg_resolve_base resolves the PR diff base — PR_BASE_SHA when it
# names a commit, else origin/BASE_REF — and emits base_sha to
# GITHUB_OUTPUT. An unresolvable base aborts with ::error::.
set -euo pipefail

sg_require_pull_request() {
	if [[ "${EVENT_NAME:-}" != 'pull_request' ]]; then
		echo "::error::This workflow requires a pull_request event" \
			"(got '${EVENT_NAME:-}'); unsupported events fail loudly" \
			"instead of silently passing. See the caller contract in" \
			"the security-guardrails README."
		return 1
	fi
}

sg_resolve_base() {
	local base="${PR_BASE_SHA:-}"
	if [[ -z "${base}" ]] ||
		! git cat-file -e "${base}^{commit}" 2>/dev/null; then
		base="origin/${BASE_REF:-}"
	fi
	if ! git cat-file -e "${base}^{commit}" 2>/dev/null; then
		echo "::error::Unable to resolve the pull request diff base" \
			"(tried '${PR_BASE_SHA:-}' then 'origin/${BASE_REF:-}');" \
			"aborting instead of silently skipping the scan."
		return 1
	fi
	local sha
	sha="$(git rev-parse --verify "${base}^{commit}")"
	echo "base_sha=${sha}" >>"${GITHUB_OUTPUT:?}"
	echo "Diff base resolved to ${sha}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	echo 'sg-resolve-base.sh is a sourced workflow helper, not a' \
		'standalone script. Source it from a workflow step and call' \
		'sg_require_pull_request and sg_resolve_base.' >&2
	exit 2
fi
