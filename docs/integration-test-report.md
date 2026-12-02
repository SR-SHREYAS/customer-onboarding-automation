# Integration Test Report — Customer Onboarding

## Executive result

The complete integration suite passed: **24 PASS, 0 FAIL, 0 SKIP, 0 BLOCKED**. It ran from 22:25:05–22:25:11 Asia/Kolkata under run prefix `IT-20261202T165505Z-2070EE3D`.

All required workflow behaviors and existing read-only database assertions passed. There are no demonstrated assessment-critical defects. A low static-review concern remains: the active `Reject Conflicting Update` response node does not explicitly configure 409, and its stale-save branch was not reached in this run.

## Environment and published routes

| Item | Verified value |
| --- | --- |
| n8n | 3.4.2 |
| PostgreSQL | 17.12 |
| Database verification | Read-only queries against `onboarding` |
| Onboarding webhook | `http://localhost:5678/webhook/onboarding/applications` |
| Approval webhook | `http://localhost:5678/webhook/onboarding/approvals` |
| Status webhook | `http://localhost:5678/webhook/f53fa49f-4855-4853-b6e8-1bc94d640407/onboarding/applications/{id}` |

No workflow, schema, infrastructure, existing record, or test assertion was changed during validation. The runner created only uniquely prefixed synthetic records.

## Active WF02 response-node inspection

| Node | Active published configuration | Verification |
| --- | --- | --- |
| Reject Invalid Decision | Valid `={{ ... }}` response body with `$json.errors`; fixed `responseCode: 400` | Confirmed; T17/T18 passed |
| Reject Decision | `responseCode: ={{ Number($json.http_code) }}` and dynamic `$json.message` | Confirmed; T11–T16 state/error contracts passed |
| Reject Conflicting Update | Response body is valid, but `options` is empty (no explicit 409) | Not confirmed as requested; stale-save branch not reached |

## Evidence

The exact synthetic request payloads, responses, durations, test assertions, and database evidence are in [integration-results.json](../tests/outputs/integration-results.json) and [individual evidence files](../tests/outputs/evidence). The prior 18/24 run was preserved at [previous full-suite evidence](../tests/outputs-previous-20261202T164736Z-F4263C48).

## Test results

| Test | Actual HTTP | Verified outcome | Result |
| --- | --- | --- | --- |
| T01 | 201, 200, 200 | LOW; approved; history and notification | PASS |
| T02 | 201, 200 | MEDIUM; manager approval; approved | PASS |
| T03 | 201, 200, 200 | HIGH; ordered manager/compliance approvals | PASS |
| T04 | 201, 200 | rejection reason and notification | PASS |
| T05 | 201, 200 | correction reason and notification | PASS |
| T06 | 201 | INCOMPLETE; Aadhaar missing | PASS |
| T07 | 201 | INCOMPLETE; business documents missing | PASS |
| T08 | 400 | validation errors; no persistence | PASS |
| T09 | 400 | format errors; no persistence | PASS |
| T10 | 201, 409 | one application and received event | PASS |
| T11 | 201, 403 | wrong role leaves state/version unchanged | PASS |
| T12 | 201, 403 | manager remains current approver | PASS |
| T13 | 201, 200, 409 | one approval event | PASS |
| T14 | 201, 409 | INCOMPLETE retained | PASS |
| T15 | 404 | nonexistent status | PASS |
| T16 | 404 | nonexistent approval | PASS |
| T17 | 201, 400 | pending state retained | PASS |
| T18 | 400 | validation errors returned | PASS |
| T19 | 400 | no undefined-risk record | PASS |
| T20 | 409, 409, 409, 409, 201 | one record and one received event | PASS |
| T21 | 201, 200, 409 | one final approval; no conflicting event | PASS |
| T22 | 201, 200 | PAN/email/mobile/recipient withheld | PASS |
| T23 | database query | all five notification types represented | PASS |
| T24 | 201, 200 | pending state/current approver persisted | PASS |

## Database consistency

The runner independently verified application status, risk, required/completed/current approvals, versions, chronological event ordering, notifications, duplicate prevention, and privacy filtering. T21 ended `APPROVED`, version 4, with exactly one `APPLICATION_APPROVED` event and no rejection event. The concurrent losing request returned 409 via the evaluated-state branch.

## Assessment readiness

**Submission-ready for the assessed functional scope.** All 24 required scenarios passed with database-backed evidence. The only remaining limitation is the unexercised stale-save response branch whose node lacks an explicit 409 setting; set it explicitly before a production hardening phase, but it did not prevent assessment compliance in the executed suite.

## Rerun command

```sh
python3 tests/run_integration_tests.py \
  --onboarding-url http://localhost:5678/webhook/onboarding/applications \
  --approval-url http://localhost:5678/webhook/onboarding/approvals \
  --status-url 'http://localhost:5678/webhook/f53fa49f-4855-4853-b6e8-1bc94d640407/onboarding/applications/{id}'
```
