# Melento Customer Onboarding

## Overview

This project implements an end-to-end customer onboarding workflow for a financial institution. It uses n8n workflows, PostgreSQL, Docker Compose, REST webhooks, and synthetic data only.

The system validates onboarding applications, verifies required mock documents, assigns a risk level and approval path, persists current state plus audit history, processes approval decisions, and provides a privacy-filtered status API.

## Architecture

~~~
Client or Postman
        |
        +--> Customer Onboarding workflow
        +--> Approval Processing workflow
        +--> Application Status Retrieval workflow
                         |
                    PostgreSQL
              applications + application_events
~~~

## Workflows

| Workflow | Purpose |
| --- | --- |
| Customer Onboarding | Validates and normalizes an application, prevents duplicates, checks documents, classifies risk, assigns approvers, and records initial events. |
| Approval Processing | Validates approval requests, enforces role/order/state, applies optimistic concurrency checks, and records decision events. |
| Application Status Retrieval | Returns current application state and ordered history while excluding PAN, email, mobile, and notification recipients. |

## Business rules

### Required onboarding fields

- application_id
- customer_name
- email
- mobile
- customer_type
- pan_number
- requested_product

Documents is an array of mock document names. high_risk_flag is boolean.

### Documents

| Customer type | Required documents |
| --- | --- |
| INDIVIDUAL | PAN, AADHAAR |
| BUSINESS | PAN, GST_CERTIFICATE, INCORPORATION_CERTIFICATE |

Missing documents create an INCOMPLETE application and a simulated notification event.

### Risk and approval rules

| Rule | Risk | Required approval |
| --- | --- | --- |
| high_risk_flag is true | HIGH | Operations Manager, then Compliance Officer |
| BUSINESS and not high risk | MEDIUM | Operations Manager |
| INDIVIDUAL + SAVINGS_ACCOUNT and not high risk | LOW | Operations Executive |

The non-high-risk individual policy supports SAVINGS_ACCOUNT only. Other products are intentionally rejected because no risk policy is defined.

### Status lifecycle

~~~
SUBMITTED -> UNDER_VERIFICATION -> PENDING_APPROVAL -> APPROVED
                                  -> REJECTED
                                  -> SENT_BACK_FOR_CORRECTION
                    -> INCOMPLETE
~~~

## Database

The application database has two primary tables:

- applications: current application data, risk/status, approvals, reason, version, and timestamps.
- application_events: chronological audit history, status transitions, actor, and simulated notification details.

The application ID is the primary key. Approval updates use the version column for optimistic concurrency control.

## Local setup

### Prerequisites

- Docker and Docker Compose
- n8n-compatible PostgreSQL credential configuration
- dbmate CLI for applying application migrations
- Optional: Postman for API requests

### Configure and start

1. Create local environment settings:

   ~~~
   cp .env.example .env
   ~~~

2. Replace all placeholder values in .env with local secrets. Do not commit .env.
3. Start the services:

   ~~~
   docker compose up -d
   ~~~

4. Wait for PostgreSQL to become healthy. n8n is available at http://localhost:5678.

### Apply application migrations

The initialization script creates the n8n and onboarding databases/users. Build a local DATABASE_URL from the application credentials and run:

~~~
export DATABASE_URL='postgres://onboarding_user:LOCAL_PASSWORD@127.0.0.1:5433/onboarding?sslmode=disable'
dbmate --url "$DATABASE_URL" --migrations-dir database/migrations up
~~~

The schema file is a database schema reference. Migrations are the reproducible schema source.

## n8n workflow setup

The configured workflow exports are in:

- submission/melento-customer-onboarding/workflows/wf01-customer-onboarding.json
- submission/melento-customer-onboarding/workflows/wf02-approval-processing.json
- submission/melento-customer-onboarding/workflows/wf03-application-status.json

To set up another local n8n instance:

1. Import the three workflow JSON files in n8n.
2. Create a PostgreSQL credential for host postgres, port 5432, database onboarding, using the local application user/password.
3. Assign that credential to the PostgreSQL nodes in each imported workflow.
4. Activate/publish every workflow.
5. Copy the production webhook URLs from n8n. Do not use webhook-test URLs.

Parameterized webhook routes can include an n8n-generated UUID prefix, so always use the URL shown by the target n8n instance.

## APIs

| Method | Route | Purpose |
| --- | --- | --- |
| POST | onboarding/applications | Submit an application |
| POST | onboarding/approvals | Submit an approval decision |
| GET | onboarding/applications/:id | Retrieve state and audit history |

Expected response codes:

- 201: application created
- 200: successful approval or status retrieval
- 400: validation failure
- 403: incorrect approver role/order
- 404: unknown application
- 409: duplicate ID or invalid/conflicting state

## Testing

The integration suite covers 24 scenarios and the final verified execution recorded:

| PASS | FAIL | SKIP | BLOCKED |
| ---: | ---: | ---: | ---: |
| 24 | 0 | 0 | 0 |

Run it against published production webhooks:

~~~
python3 tests/run_integration_tests.py \
  --onboarding-url "YOUR_PUBLISHED_ONBOARDING_URL" \
  --approval-url "YOUR_PUBLISHED_APPROVAL_URL" \
  --status-url "YOUR_PUBLISHED_STATUS_URL_WITH_{id}"
~~~

The runner creates synthetic IDs, retains its records for review, and performs read-only database consistency checks.

Prepared Postman files are available in demo/postman. Select the local environment and update endpoint variables if your local n8n instance publishes different URLs.

## Limitations

- All records, documents, notifications, and approval reasons are synthetic.
- Notifications are stored as event details; no email is sent.
- Document verification validates mock document names/presence only.
- Authentication and authorization are simulated for this assessment.
- The stale-version save-conflict branch has not been deterministically fault-injected, although concurrent decision consistency was verified.
- This is an assessment implementation, not a production banking system.
