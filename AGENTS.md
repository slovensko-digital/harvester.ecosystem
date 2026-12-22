# Harvester

Rails 8.1 worker (no web process) that downloads public data (ITMS2014+, MetaIS, slovensko.sk public
authority e-desks and services) into the database behind ekosystem.slovensko.digital.
How it works: [`docs/how-it-works/`](docs/how-it-works/).

## Commands

```bash
docker compose up -d             # Postgres, Redis
bin/setup
bundle exec rspec                # RSpec
bundle exec rake itms:sync       # run one sync by hand (see lib/tasks/)
```

## Rules

- Each source has its own namespace (`Itms::`, `Metais::`, `Upvs::`) in models, jobs and `lib/tasks/`.
  A new source follows the same shape and gets a schedule in `config/clock.rb`.
- Jobs are Sidekiq (`config/sidekiq.yml`); downloads go through `HarvesterUtils::Downloader`.
- Changes to tables that ekosystem.slovensko.digital publishes need a docs PR in www.ecosystem, as in datahub.
- Never change: `.github/`, `config/credentials*`, `AGENTS.md`, `CODEOWNERS`.
- This repo is public.

## Docs to update with the code

| When you change | Update |
|---|---|
| a source (`app/models/<source>/*`, `app/jobs/<source>/*`, `lib/tasks/<source>.rake`) | `docs/how-it-works/01-overview.md` (Sources) |
| `config/clock.rb` | `01-overview.md` (Schedule) |
