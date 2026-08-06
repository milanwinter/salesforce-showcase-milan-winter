# Salesforce Showcase — Milan Winter

Portfolio demo built with Salesforce DX to showcase Apex, LWC, integrations, async processing, and enterprise patterns.

**Author:** Milan Winter  
**Stack:** Salesforce DX, Apex, LWC, Flow, Platform Events / Queueable, Named Credentials

## Project vision

A production-style AI model subscription platform: sell different AI models on tiered plans with usage limits, while tracking standalone license requirements per product.

## Data model

```
Account
   └── Customer_Subscription__c ──► Subscription_Plan__c ──► AI_Model__c
                                           (limits: tokens, RPM, storage)

License__c  ◄── Product_License_Requirement__c ──► AI_Model__c
(standalone)         (junction: required / optional)
```

| Object | Purpose |
| ------ | ------- |
| `AI_Model__c` | Product catalog — GPT-4o, Claude, etc. |
| `Subscription_Plan__c` | Tier per model with token limits, RPM, pricing |
| `Customer_Subscription__c` | Customer's active subscription + usage tracking |
| `License__c` | Standalone license catalog (regulatory, compliance, deployment) |
| `Product_License_Requirement__c` | Which licenses each model requires |

## Development roadmap

| Phase | Focus | Status |
| ----- | ----- | ------ |
| 1 | Data model — custom objects, fields, relationships | Complete |
| 2 | LWC wizard — create records, line items, submit | Complete |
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
