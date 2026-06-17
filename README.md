# Salesforce Showcase — Milan Winter

Portfolio demo built with Salesforce DX to showcase Apex, LWC, integrations, async processing, and enterprise patterns.

**Author:** Milan Winter  
**Stack:** Salesforce DX, Apex, LWC, Flow, Platform Events / Queueable, Named Credentials

## Project vision

A production-style mini app (Quote / Deal Desk theme) designed for job applications: readable architecture, bulk-safe Apex, tested code, and a short demo video walkthrough.

## Development roadmap

| Phase | Focus | Status |
| ----- | ----- | ------ |
| 1 | Data model — custom objects, fields, relationships | Planned |
| 2 | LWC wizard — create records, line items, submit | Planned |
| 3 | Business rules — discount thresholds, approval routing | Planned |
| 4 | Manager approval inbox LWC | Planned |
| 5 | Async processing — Queueable / Platform Events | Planned |
| 6 | REST callout — Named Credential, mock ERP sync | Planned |
| 7 | Security — permission sets, FLS, sharing | Planned |
| 8 | Tests — bulk scenarios, edge cases, high coverage | Planned |

## Prerequisites

- [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli)
- A Dev Hub–enabled org (Trailhead Playground or Developer Edition)

## Quick start

```bash
# Authenticate Dev Hub (one time)
sf org login web --set-default-dev-hub --alias DevHub

# Create a scratch org
sf org create scratch --definition-file config/project-scratch-def.json --alias showcase --set-default

# Push source
sf project deploy start

# Open the org
sf org open
```

## Project structure

```
force-app/main/default/   # Metadata source
config/                   # Scratch org definition
scripts/                  # Apex / SOQL utilities
```

## Connect to a dev org (instead of scratch)

```bash
sf org login web --alias showcase-dev --set-default
sf project deploy start
```

## License

Private portfolio project. All rights reserved.
