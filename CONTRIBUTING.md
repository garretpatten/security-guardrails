# Contributing

Participants are expected to follow the [Code of Conduct](./CODE_OF_CONDUCT.md).

## Issues

Security vulnerabilities are **not** tracked in public issues until addressed; see **[SECURITY.md](./SECURITY.md)**.

Use [GitHub Issues](https://github.com/garretpatten/security-guardrails/issues) with the **Bug report** or **Feature request** form. Include the consumer workflow snippet, failing job logs (redacted), and the pinned workflow ref you use.

## Pull requests

- Branch from **`master`**, focused scope per PR.
- Pin third-party actions to full commit SHAs; let Dependabot propose bumps.
- Keep scanners **high-signal**: prefer verified secrets, ERROR-severity SAST, and CRITICAL/HIGH dependency findings.
- Document breaking workflow input changes in the upcoming tagged release's notes.

### Checks (from repo root)

```bash
npm install

npm run lint
```

Or step by step:

```bash
npx prettier --check .
npx markdownlint-cli2 "**/*.md" "#node_modules"
yamllint .github .yamllint .markdownlint.yaml
actionlint
shellcheck .github/scripts/*.sh scripts/*.sh
find tests -type f \( -name '*.bats' -o -name '*.bash' \
  -o -name '*.sh' -o -path 'tests/stubs/*' \) -print0 |
  xargs -0 shellcheck -x
```

Install **actionlint**, **yamllint**, and **shellcheck** locally if missing (`brew install actionlint`, `pip install yamllint`, `apt install shellcheck`). **`npm run lint`** mirrors CI **Quality Checks** for this repo (prettier, markdownlint, yamllint on all `.github/` YAML, actionlint) and additionally lints the extracted workflow shell.

### Unit tests (bats)

The branch-heavy workflow shell (config resolvers, diff-base resolution,
changed-file discovery, TruffleHog exit-code classification) lives in
`.github/scripts/` and is unit-tested with
[bats-core](https://github.com/bats-core/bats-core):

```bash
npm run test:shell
```

Install a local bats with helper libraries (into untracked `.tools/`) when no
system bats is available:

```bash
./scripts/install-bats.sh
```

Documentation-only changes still need **`prettier`** and **`markdownlint`** on touched Markdown files.
