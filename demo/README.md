# Melento Customer Onboarding — Video Demonstration Guide

## Purpose

This guide prepares a repeatable local demonstration using Postman, n8n, and TablePlus. The collection contains fictional fixed demonstration IDs from DEMO-001 to DEMO-008, complete request bodies, URLs, and Postman assertions. After importing and selecting the supplied environment, select a request, click Send, explain the response, then inspect n8n and TablePlus.

The collection was prepared from the published webhook metadata and verified 24/24 integration evidence. It has not been sent live with these fixed IDs, so reset local DEMO records before recording.

## Prerequisites

- Docker Compose services are running and healthy.
- n8n is available at http://localhost:5678.
- Postman desktop app or web client is available.
- TablePlus can connect to the local onboarding database with the existing local connection.
- The three workflows remain active and published.

Do not record or display credentials. The supplied Postman environment contains only webhook URLs.

## Import Postman assets

1. In Postman, choose Import and select demo/postman/onboarding.postman_collection.json.
2. Import demo/postman/local.postman_environment.json.
3. Select Melento Local Published Webhooks from the environment picker.
4. Open Melento — Customer Onboarding System.
5. Send requests top-to-bottom by folder. The intended video uses individual Send clicks, not the Collection Runner.

Environment variables:

| Variable | Purpose |
| --- | --- |
| onboarding_url | Published WF01 POST webhook |
| approval_url | Published WF02 POST webhook |
| status_url | Published WF03 GET webhook base, including UUID prefix |

## Reset before rehearsal or recording

In TablePlus, connected to the onboarding database, review then execute the following only when you intend to reset demonstration IDs:

    BEGIN;

    DELETE FROM application_events
    WHERE application_id LIKE 'DEMO-%';

    DELETE FROM applications
    WHERE application_id LIKE 'DEMO-%';

    COMMIT;

This removes only demonstration rows. It preserves schemas, migrations, indexes, constraints, n8n workflows, credentials, and non-demo records. To abandon before commit, use ROLLBACK instead of COMMIT. No reset was performed while generating these assets.

Before or after a reset, inspect demo state with:

    SELECT
      a.application_id, a.status, a.risk_level, a.current_approver,
      a.completed_approvals, a.version, e.event_id, e.event_type,
      e.previous_status, e.new_status, e.actor, e.details, e.created_at
    FROM applications a
    LEFT JOIN application_events e ON e.application_id = a.application_id
    WHERE a.application_id LIKE 'DEMO-%'
    ORDER BY a.application_id, e.event_id;

Do not run broad delete or truncate commands during recording.

## Exact recording order

Follow folder and request numbers exactly. Every dependency is established by an earlier request.

| Folder | Requests | Expected story |
| --- | --- | --- |
| 01 — Successful Individual Onboarding | 4 | DEMO-001 goes from pending Executive approval to approved. |
| 02 — High-Risk Two-Level Approval | 6 | DEMO-002 stays pending after Manager approval, then Compliance approves. |
| 03 — Rejected Application | 3 | DEMO-003 is rejected with a reason and event. |
| 04 — Exception Handling | 8 | Duplicate, validation, missing document, wrong-role, and 404 handling. |
| 05 — Additional Business Cases | 7 | DEMO-007 business approval and DEMO-008 correction. |

### Folder 01 — Successful Individual Onboarding

1. Submit DEMO-001: expect 201, LOW, PENDING_APPROVAL, and OPERATIONS_EXECUTIVE.
   Inspect latest WF01 execution. In TablePlus show APPLICATION_RECEIVED, VERIFICATION_STARTED, and APPROVAL_ASSIGNED.
2. Get DEMO-001: expect 200 privacy-filtered status/history. Inspect WF03 execution.
3. Approve DEMO-001: expect 200 APPROVED. Inspect WF02 and show version increase, completed approval, and APPLICATION_APPROVED.
4. Get final DEMO-001: explain final history and simulated notification event.

### Folder 02 — High-Risk Two-Level Approval

1. Submit DEMO-002: expect HIGH and Operations Manager.
2. Get DEMO-002: explain high-risk priority.
3. Manager approval: expect 200 but PENDING_APPROVAL; Compliance Officer becomes current.
4. Get pending status: show INTERMEDIATE_APPROVAL.
5. Compliance approval: expect final APPROVED.
6. Get final history: show both completed roles, intermediate approval, and final approval.

### Folder 03 — Rejected Application

1. Submit DEMO-003.
2. Reject DEMO-003: expect REJECTED with supplied reason.
3. Get DEMO-003: show decision_reason and APPLICATION_REJECTED. In TablePlus, event details show the simulated notification.

### Folder 04 — Exception Handling

1. Resubmit DEMO-001: expect 409. Do not reset after Folder 01.
2. Submit DEMO-004: email is intentionally absent; expect 400 errors and no row.
3. Submit DEMO-005: Aadhaar is absent; expect 201 INCOMPLETE.
4. Get DEMO-005: show missing_documents and DOCUMENTS_MISSING.
5. Submit DEMO-006: expect MEDIUM risk and Operations Manager.
6. Approve DEMO-006 as Executive: expect 403.
7. Get DEMO-006: show it is still PENDING_APPROVAL with Manager current.
8. Get DEMO-NOT-FOUND: expect 404.

### Folder 05 — Additional Business Cases

1. Submit DEMO-007: expect MEDIUM and Manager assignment.
2. Get DEMO-007: verify MEDIUM and Manager.
3. Manager approval: expect APPROVED.
4. Get final DEMO-007: show business approval event.
5. Submit DEMO-008: pending Executive approval.
6. Send DEMO-008 back for correction: expect SENT_BACK_FOR_CORRECTION with reason.
7. Get DEMO-008: show CORRECTION_REQUESTED history.

## n8n and TablePlus inspection

For submissions inspect WF01 validation, document branch, risk/approver routing, and response. For all decisions inspect WF02 evaluator input, selected response, and database action. For status reads inspect WF03 privacy-filtered response and ordered history. Do not edit workflows while recording.

In TablePlus, sort application_events by event_id ascending and filter by named DEMO ID. Good records are DEMO-001 for low-risk approval, DEMO-002 for sequential approval, DEMO-003 for rejection, DEMO-005 for missing documents, DEMO-006 for unchanged state, DEMO-007 for business approval, and DEMO-008 for correction.

The status API intentionally withholds PAN, email, mobile, and notification recipients. Use TablePlus to explain that notification persistence is simulated.

## Rehearsal checklist

1. Confirm services and workflows are published.
2. Execute the scoped DEMO reset SQL.
3. Import/select the environment and send all 28 requests in order.
4. Confirm the Postman Tests tab passes after every request.
5. Rehearse Postman response, matching n8n execution, and TablePlus row/history transitions.
6. Reset only DEMO records again before the recorded take.

If a request is unexpected, inspect its application/event state, reset only DEMO records, and rehearse again. Never use real customer data.
