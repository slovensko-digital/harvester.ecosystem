# 01 Overview

## System map

```mermaid
flowchart LR
  itms[ITMS2014+ API]
  metais[MetaIS]
  upvs[slovensko.sk open data<br/>e-desks, services with forms]

  subgraph H["harvester.ecosystem (Rails 8.1, worker only)"]
    clock[[Clockwork<br/>config/clock.rb]]
    sk[[Sidekiq jobs]]
    db[(Postgres<br/>itms, metais, upvs tables)]
  end

  eco[ekosystem.slovensko.digital<br/>API and open data]

  clock --> sk
  itms --> sk
  metais --> sk
  upvs --> sk
  sk --> db
  db --> eco
```

## Sources

| Source | Code | What it syncs |
|---|---|---|
| ITMS2014+ | `Itms::*`, `app/jobs/itms/*`, `lib/tasks/itms.rake` | EU funds: operational programmes, calls, projects, procurements, payment claims, suppliers, codelists. `Itms::SyncAllJob` fans out to one job per entity type; `Itms::DetectApiChangeJob` watches for API changes |
| MetaIS | `Metais::*`, `app/jobs/metais/*`, `lib/tasks/mateis.rake` | Public IT projects and ISVS with their versions and documents; `DiffConsecutiveVersionsJob` records changes |
| slovensko.sk | `Upvs::*`, `app/jobs/upvs/*`, `lib/tasks/upvs.rake` | Public authority e-desks (all and active) and services with forms |

## Schedule (`config/clock.rb`)

| When | Task |
|---|---|
| 02:30 | `metais:sync_codelists` |
| 03:00 | `metais:sync` |
| 05:00 | `itms:sync` |
| 09:00 | `itms:detect_api_changes` |
| Sunday 04:00 | `upvs:public_authority_edesks:sync`, `upvs:public_authority_active_edesks:sync`, `upvs:services_with_forms:sync` |

## Open questions

- How ekosystem.slovensko.digital reads these tables (shared database or export).
