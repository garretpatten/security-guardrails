#!/usr/bin/env bash
# Three-way config resolver for the security-guardrails reusable
# workflow. Sourced by workflow steps via SG_SCRIPTS; not standalone.
#
# sg_resolve_config <path> keeps a consumer-owned config file when one
# exists; otherwise it fetches the default from the reusable
# workflow's own repository at the pinned job SHA
# (WORKFLOW_REPO@WORKFLOW_SHA), then from mutable master as a
# announced last resort (::notice::), and fails loudly with ::error::
# when neither is reachable. The resolved path is emitted to
# GITHUB_OUTPUT as `path=` so later steps can consume it.
set -euo pipefail

sg_resolve_config() {
	local path="${1:?usage: sg_resolve_config <path>}"
	if [[ -f "${path}" ]]; then
		echo "Using consumer ${path}."
	else
		local base_url='https://raw.githubusercontent.com'
		local fallback_repo='garretpatten/security-guardrails'
		local tmp
		tmp="$(mktemp)"
		local url
		url="${base_url}/${WORKFLOW_REPO:?}/${WORKFLOW_SHA:?}/${path}"
		local fallback_url
		fallback_url="${base_url}/${fallback_repo}/master/${path}"
		mkdir -p "$(dirname "${path}")"
		if curl -fsSL "${url}" -o "${tmp}"; then
			mv "${tmp}" "${path}"
			echo "Fetched default ${path} from" \
				"${WORKFLOW_REPO}@${WORKFLOW_SHA}."
		elif curl -fsSL "${fallback_url}" -o "${tmp}"; then
			mv "${tmp}" "${path}"
			echo "::notice::Fetched default ${path} from" \
				"${fallback_repo}@master (mutable fallback," \
				"last resort)."
		else
			rm -f "${tmp}"
			echo "::error::No ${path} in the consumer repository" \
				"and the security-guardrails default could not be" \
				"fetched."
			return 1
		fi
	fi
	if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
		echo "path=${path}" >>"${GITHUB_OUTPUT}"
	fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	echo 'sg-resolve-config.sh is a sourced workflow helper, not a' \
		'standalone script. Source it from a workflow step and call' \
		'sg_resolve_config <path>.' >&2
	exit 2
fi
