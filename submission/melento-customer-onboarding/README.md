# Melento Customer Onboarding

## Overview

This project implements a local financial-institution customer onboarding workflow using n8n, PostgreSQL, Docker Compose, and REST webhooks. It accepts an application, validates and normalizes it, verifies mock document names, classifies risk, routes approvals, stores the current state and audit history, and returns a privacy-filtered status view.

The business problem is to make an onboarding journey explainable and traceable: a customer can be submitted once, document gaps are visible, approvers act in the required order, and every material transition has persisted history and a simulated notification.

The final verified integration run passed 24 of 24 scenarios. This package is a minimal reproducible submission; it does not include development reports, historical remediation evidence, database volumes, real credentials, or a demonstration video.

## Architecture

~~~
Postman or client
        |
        +--> WF01 Customer Onboarding  ----+
        +--> WF02 Approval Processing  ----+--> PostgreSQL onboarding database
        +--> WF03 Application Status   ----+       applications + application_events
~~~

Docker Compose runs PostgreSQL 17 and n8n 3.4.2. n8n itself stores its metadata in a separate n8n database. The application workflows use the onboarding database.

## Workflows

| Workflow | Webhook/API | Responsibility |
| --- | --- | --- |
| WF01 Customer Onboarding | POST onboarding/applications | Validates input, normalizes values, prevents duplicates, checks documents, classifies risk, assigns approvers, persists application/events, and returns 201/400/409. |
| WF02 Approval Processing | POST onboarding/approvals | Validates decisions, retrieves state, enforces role/order, applies optimistic version checks, persists decisions/events, and returns 200/400/403/404/409. |
| WF03 Application Status Retrieval | GET onboarding/applications/:id | Returns current application and chronological history; returns 404 when absent and omits PAN, email, mobile, and notification recipients. |

The workflow JSON files in workflows were exported from the active published n8n instance through the n8n CLI. Only nonfunctional shared-owner metadata was removed because it contained a personal email address. Workflow nodes, connections, parameters, and credential references remain direct export content. Credential secrets are not present and must be remapped after import.

## Assessment requirement coverage

| Requirement | Implementation |
| --- | --- |
| Mandatory fields/normalization | WF01 Code validation and PostgreSQL persistence |
| Duplicate prevention | applications primary key plus conflict response |
| Document verification | Mock document arrays and INCOMPLETE path |
| Risk classification | HIGH flag priority, BUSINESS MEDIUM, individual savings LOW |
| Approval hierarchy | LOW Executive; MEDIUM Manager; HIGH Manager then Compliance |
| Outcomes | APPROVED, REJECTED, SENT_BACK_FOR_CORRECTION |
| Audit and notifications | application_events with simulated notification details |
| Status tracking | applications current state plus ordered event history |
| Privacy | WF03 allow-lists output and removes recipient detail |
| Exceptions | validation, duplicate, missing docs, wrong role/order, absent ID, invalid state, and concurrency tests |

## Data model and status tracking

The applications table is the current application record. Important fields are application_id, customer identity/contact values, customer_type, PAN, requested product, documents, missing_documents, high_risk_flag, risk_level, status, required_approvals, completed_approvals, current_approver, decision_reason, version, and timestamps.

The application_events table is append-only historical evidence. Important fields are event_id, application_id, event_type, previous_status, new_status, actor, details, and created_at. Events include APPLICATION_RECEIVED, VERIFICATION_STARTED, DOCUMENTS_MISSING, APPROVAL_ASSIGNED, INTERMEDIATE_APPROVAL, APPLICATION_APPROVED, APPLICATION_REJECTED, and CORRECTION_REQUESTED.

State lifecycle:

~~~
SUBMITTED -> UNDER_VERIFICATION -> PENDING_APPROVAL -> APPROVED
                                  -> REJECTED
                                  -> SENT_BACK_FOR_CORRECTION
                    -> INCOMPLETE
~~~

WF02 updates only an expected version/current state. This optimistic concurrency predicate prevents a second decision from creating a conflicting final state.

## Risk, documents, and approvals

| Customer/risk rule | Risk | Required approvals |
| --- | --- | --- |
| high_risk_flag = true | HIGH | OPERATIONS_MANAGER, then COMPLIANCE_OFFICER |
| customer_type = BUSINESS and not high risk | MEDIUM | OPERATIONS_MANAGER |
| INDIVIDUAL + SAVINGS_ACCOUNT and not high risk | LOW | OPERATIONS_EXECUTIVE |

Required mock documents are PAN plus AADHAAR for individuals, and PAN plus GST_CERTIFICATE plus INCORPORATION_CERTIFICATE for businesses. A non-high-risk individual product other than SAVINGS_ACCOUNT is intentionally rejected because no risk policy is defined.

## API documentation

### POST onboarding/applications

Mandatory request fields:

| Field | Type | Notes |
| --- | --- | --- |
| application_id | string | Unique, maximum 64 characters |
| customer_name | string | Required |
| email | string | Email format |
| mobile | string | Ten digits |
| customer_type | string | INDIVIDUAL or BUSINESS |
| pan_number | string | Five letters, four digits, one letter |
| requested_product | string | Normalized to upper snake case |
| documents | string array | Mock document names |
| high_risk_flag | boolean | Defaults false when omitted |

Responses: 201 created/pending or incomplete; 400 invalid input/policy; 409 duplicate ID.

### POST onboarding/approvals

Request fields: application_id string, approver_role string, decision string, and reason string for REJECTED or SENT_BACK_FOR_CORRECTION.

Responses: 200 recorded; 400 validation; 403 incorrect role/order; 404 absent application; 409 final/ineligible/concurrent state.

### GET onboarding/applications/:id

Returns 200 with:

~~~
{
  "success": true,
  "application": { "application_id": "...", "status": "...", "risk_level": "..." },
  "history": [{ "event_type": "...", "new_status": "..." }]
}
~~~

Returns 404 for an absent application. PAN, email, mobile, and recipient fields are excluded.

## Three mandatory verified scenarios

The JSON files under tests/scenarios are direct selected evidence from the final 24/24 integration run. They include each exact synthetic request, actual HTTP response, and database evidence. The snippets below are actual live response outputs; timestamps and generated IDs identify that test run.

### 1. Successful individual onboarding

Input:

~~~
{
  "application_id": "IT-20261202T165505Z-2070EE3D-T01",
  "customer_name": "Integration Test Customer",
  "email": "integration.test@example.invalid",
  "mobile": "9000000000",
  "customer_type": "INDIVIDUAL",
  "pan_number": "ABCDE1234F",
  "requested_product": "SAVINGS_ACCOUNT",
  "documents": ["PAN", "AADHAAR"],
  "high_risk_flag": false
}
~~~

Actual submission output, HTTP 201:

~~~
{
  "success": true,
  "application_id": "IT-20261202T165505Z-2070EE3D-T01",
  "status": "PENDING_APPROVAL",
  "risk_level": "LOW",
  "required_approvals": ["OPERATIONS_EXECUTIVE"],
  "current_approver": "OPERATIONS_EXECUTIVE"
}
~~~

After Executive approval, the actual status response was APPROVED with completed_approvals containing OPERATIONS_EXECUTIVE and an APPLICATION_APPROVED history event.

### 2. High-risk two-level approval

Input variation: the same valid individual fields, with high_risk_flag set to true.

Actual submission output, HTTP 201:

~~~
{
  "success": true,
  "application_id": "IT-20261202T165505Z-2070EE3D-T03",
  "status": "PENDING_APPROVAL",
  "risk_level": "HIGH",
  "required_approvals": ["OPERATIONS_MANAGER", "COMPLIANCE_OFFICER"],
  "current_approver": "OPERATIONS_MANAGER"
}
~~~

Actual Manager approval output was HTTP 200 and remained PENDING_APPROVAL with completed_approvals containing OPERATIONS_MANAGER and current_approver COMPLIANCE_OFFICER. The subsequent Compliance Officer approval returned HTTP 200 APPROVED. See tests/scenarios/high-risk-two-level-approval.actual.json for all exact requests/responses.

### 3. Rejected application

Input: valid LOW-risk individual application. Approval input:

~~~
{
  "application_id": "IT-20261202T165505Z-2070EE3D-T04",
  "approver_role": "OPERATIONS_EXECUTIVE",
  "decision": "REJECTED",
  "reason": "Integration test reason"
}
~~~

Actual output, HTTP 200:

~~~
{
  "success": true,
  "application_id": "IT-20261202T165505Z-2070EE3D-T04",
  "status": "REJECTED",
  "risk_level": "LOW",
  "completed_approvals": [],
  "current_approver": null,
  "decision_reason": "Integration test reason"
}
~~~

See tests/scenarios/rejected-application.actual.json for the corresponding submission and approval evidence.

## Verified integration testing

The supplied development verification completed 24 PASS, 0 FAIL, 0 SKIP, and 0 BLOCKED. It covered successful LOW/MEDIUM/HIGH routing, both high-risk stages, rejection, correction, document gaps, malformed input, duplicate submissions, wrong/out-of-order approvers, duplicate decisions, incomplete applications, absent IDs, invalid decisions, unsupported policy, concurrent submissions/decisions, privacy, notifications, and pending persistence.

The dependency-free tests/run_integration_tests.py runner is included for reproducibility. Historical outputs are intentionally excluded; the three selected actual scenario-evidence files are included as reviewer artifacts. Supply the published endpoint URLs as command arguments when rerunning the suite on a fresh local instance.

## Local setup

1. Copy the credential-free environment template:

   ~~~
   cp .env.example .env
   ~~~

2. Edit .env locally and replace every replace_me value with local secrets. Do not commit .env.
3. Start services:

   ~~~
   docker compose up -d
   ~~~

4. Wait for PostgreSQL to become healthy and open n8n at http://localhost:5678.

### Database migration

The PostgreSQL init script creates the n8n and onboarding databases/users. Apply the application schema with dbmate after constructing DATABASE_URL locally from the app database credentials:

~~~
export DATABASE_URL='postgres://onboarding_user:LOCAL_PASSWORD@127.0.0.1:5433/onboarding?sslmode=disable'
dbmate --url "$DATABASE_URL" --migrations-dir database/migrations up
~~~

Do not put a real URL or password in this README, source control, or the Postman environment. The database/schema.sql file is an exported schema reference; migrations are the reproducible application-schema source.

## n8n import, credentials, publishing, and webhooks

1. In n8n, create a PostgreSQL credential for the application database: host postgres, port 5432, database onboarding, and the local application username/password from .env.
2. Import each JSON file from workflows through the n8n workflow import UI.
3. Open database nodes in imported workflows and assign the new PostgreSQL credential. Exported credential IDs/names are references only and do not contain secrets.
4. Activate/publish each workflow.
5. Copy each published production webhook URL from n8n. Do not use webhook-test URLs.
6. Update the Postman environment endpoint variables if the imported instance generates different URLs. In particular, verify the status webhook base because parameterized webhook routes can contain an n8n-generated UUID prefix.

## Postman demonstration assets

Import postman/onboarding.postman_collection.json and postman/local.postman_environment.json. Select the imported environment, then run the 28 numbered requests top-to-bottom after clearing only DEMO application/event data in your disposable local recording database. The environment ships with the verified local published URLs; a newly imported n8n instance may register different production URLs, so update only those endpoint variables after copying URLs from n8n.

## Optional integration-suite rerun

From the package root, run the included standard-library runner using the three production URLs copied from your own n8n instance:

~~~
python3 tests/run_integration_tests.py \
  --onboarding-url "YOUR_PUBLISHED_ONBOARDING_URL" \
  --approval-url "YOUR_PUBLISHED_APPROVAL_URL" \
  --status-url "YOUR_PUBLISHED_STATUS_URL_WITH_ID_PLACEHOLDER"
~~~

For the status URL, retain the runner placeholder such as {id} in place of the application ID. The runner generates synthetic IDs and performs read-only application-database verification through the local Compose service.

## Assumptions and limitations

- Customer details, document names, notifications, and approval reasons are synthetic.
- Notifications are persisted simulated events; no email is delivered.
- Document verification is name/presence validation, not real KYC/OCR.
- Authentication and authorization are simulated for this assessment.
- The non-high-risk individual policy covers SAVINGS_ACCOUNT only.
- The stale-version save-conflict responder was not deterministically exercised. The active response node should be explicitly checked for HTTP 409 before production hardening; the evaluated-state concurrency path was verified in the integration suite.
- This is an assessment implementation, not a production banking system. Production hardening would add authentication, authorization, monitoring, reconciliation/retry, and operational controls.
