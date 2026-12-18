# CLAUDE.md

Guidance for AI-assisted work in this repository.

## What this repository is

A mono repository of Helm charts for private home-lab Kubernetes clusters. Charts live under
`charts/stable/<chart>/` (released) and `charts/incubator/<chart>/` (not released). Several charts
build on the `common` library chart; mixin charts (`*-mixin`) only render extra manifests.

## Branching and releases

- Default branch is `main`; there is no `develop` branch. This repository deliberately deviates from
  the portfolio's develop/master branching model (`.github/settings.yml` overrides `default_branch`).
- Work on a feature branch and open a pull request against `main`.
- `charts-release.yaml` runs chart-releaser on every push to `main` and publishes each chart whose
  `version` changed to the GitHub Pages Helm repository (`gh-pages` branch). Never edit `gh-pages`
  by hand.
- Every change inside a chart directory needs a `version` bump in its `Chart.yaml` (SemVer);
  `ct lint` in CI fails otherwise. Avoid touching chart files you don't intend to release.

## Commands

| Command | Purpose |
|---|---|
| `task setup` | Install pre-commit hooks |
| `task lint` | pre-commit on all files, then `ct lint --all` (Docker) |
| `task check` | Aggregate quality gate (currently `lint`) |
| `task docs` | Regenerate every chart README with helm-docs (pinned container, also a pre-commit hook) |
| `CHART_TYPE=stable CHART=<name> task chart:lint` | `helm lint` one chart (runs `helm dependency update`) |
| `CHART_TYPE=stable CHART=<name> task chart:ct-lint` | `ct lint` one chart |

## Conventions

- Chart `README.md` files are generated from `charts/README.md.gotmpl` plus the chart's own
  `README.md.gotmpl`; edit the templates or `values.yaml` comments, then run `task docs`. The
  helm-docs pre-commit hook regenerates them automatically on commit.
- Document every value in `values.yaml` with a `# --` helm-docs comment.
- New external chart repositories used as dependencies must be added to `chart-repos` in
  `.github/ct-lint.yaml`.
- Renovate (`renovate.json5`, extending `nolte/gh-plumbing`) bumps chart dependencies and the chart
  version together; keep its `packageRules` narrow.
- Repository settings are managed as code in `.github/settings.yml` (Probot Settings app); don't
  change them in the GitHub UI.
