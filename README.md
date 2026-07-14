# Lux GitHub Actions

Official GitHub Actions for [Lux](https://luxdb.dev). Run Lux from your CI/CD
with a Lux API key, no raw database credentials required.

Each action lives in its own subdirectory and is referenced by path:

| Action | Use |
| --- | --- |
| `lux-db/actions/setup@v1` | Install the Lux CLI on the runner |
| `lux-db/actions/migrate@v1` | Apply pending migrations to a project |
| `lux-db/actions/migrate-status@v1` | Show applied vs pending migrations (PR check) |

## Authentication

All actions authenticate with a **Lux API key** (`lux_...`), created in the
Lux Cloud dashboard under Tokens. Store it as an encrypted GitHub Actions
secret (e.g. `LUX_API_KEY`) and pass it as the `api-key` input. You never need
the instance's raw database password.

## `migrate`

Apply pending migrations before a deploy. Idempotent: only unapplied migrations
run.

```yaml
- uses: lux-db/actions/migrate@v1
  with:
    api-key: ${{ secrets.LUX_API_KEY }}
    project: my-project
```

Inputs:

- `api-key` (required) — Lux API key.
- `project` (required) — project name, ID, or slug.
- `dir` (optional, default `lux/migrations`) — migration directory.
- `version` (optional, default `latest`) — Lux CLI version to install.

A typical deploy gate:

```yaml
jobs:
  migrate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: lux-db/actions/migrate@v1
        with:
          api-key: ${{ secrets.LUX_API_KEY }}
          project: my-project

  deploy:
    needs: migrate
    runs-on: ubuntu-latest
    steps:
      - run: echo "deploy after migrations applied"
```

## `migrate-status`

Print applied vs pending migrations, handy on pull requests to see drift.

```yaml
- uses: lux-db/actions/migrate-status@v1
  with:
    api-key: ${{ secrets.LUX_API_KEY }}
    project: my-project
```

Set `check: true` to turn it into a gate that **fails the job** when any
migration is unapplied (needs CLI >= 0.25.0):

```yaml
- uses: lux-db/actions/migrate-status@v1
  with:
    api-key: ${{ secrets.LUX_API_KEY }}
    project: my-project
    check: true
```

## `setup`

Just install the CLI, then run any `lux` command yourself.

```yaml
- uses: lux-db/actions/setup@v1
  with:
    version: latest # or a pinned version like "0.24.0"
- run: |
    lux login "${{ secrets.LUX_API_KEY }}"
    lux exec my-project PING
```

## Versioning

Actions are tagged together. Pin to a major (`@v1`) for stability, or a full
release for reproducibility. The Marketplace is not used (these live in one
repo); reference them by path as shown above.
