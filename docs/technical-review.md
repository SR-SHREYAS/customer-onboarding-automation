# Technical Review — Customer Onboarding Workflows

## Scope and conclusion

This review is based on read-only inspection of active published n8n workflows, the PostgreSQL schema/migrations, and the live 24-case integration run. All required scenarios passed with independent database assertions: **24 PASS, 0 FAIL**.

The assessed workflow is functionally submission-ready. The findings below distinguish demonstrated assessment functionality from future production hardening.

## Confirmed implementation

- Customer onboarding validates/normalizes input, prevents duplicate IDs through the primary key, records initial events, verifies document requirements, classifies risk, assigns approvers, and persists notifications.
- Approval processing validates decisions, enforces status/role/order, applies optimistic version checks, records terminal/intermediate events, and returns correct evaluated 403/404/409 responses in the executed paths.
- Status retrieval provides ordered history, returns 404 for absent IDs, and excludes PAN, email, mobile, and notification recipients.
- Inspected PostgreSQL nodes use query replacements for user-supplied values. The schema provides primary/foreign keys, constraints, and event-history indexing.

## Published response-node verification

| Node | Result |
| --- | --- |
| Reject Invalid Decision | Valid dynamic expression with fixed HTTP 400 and validation error array; T17/T18 passed. |
| Reject Decision | Dynamic `Number($json.http_code)` and `$json.message`; T11–T16 and T21 passed. |
| Reject Conflicting Update | Does not have explicit HTTP 409 in active `options`; its stale-save branch was not reached by the concurrency execution. |

## Findings

| Severity | Finding | Evidence | Recommendation |
| --- | --- | --- |
| LOW | Stale-save conflict responder omits explicit 409 | `Reject Conflicting Update` has empty options. T21 still passed because its losing request reached the evaluated-state `Reject Decision` branch, which returned 409. | Set explicit 409 before production hardening; add deterministic stale-version coverage when practical. |
| MEDIUM (future production) | Multi-node state transitions are not one database transaction | Registration, verification, and routing use separate workflow database operations; downstream execution failure could leave an intermediate state. This was not fault-injected. | Add transactional grouping or a reconciliation/retry design in a future production iteration. |
| INFORMATIONAL | Authentication is simulated | T22 confirms sensitive fields are filtered, but the local status webhook has no authn/authz. | Add authentication, authorization, rate limiting, and operational logging for production. |
| INFORMATIONAL | Individual non-savings products remain policy-rejected | T19 correctly returns 400 rather than create an undefined risk. | Retain this documented policy assumption unless a new policy is approved. |

## Database consistency

The suite verified current state and event history independently of HTTP success responses: statuses, risks, approvers, versions, event ordering, notifications, duplicate prevention, high-risk sequencing, concurrent decisions, and privacy filtering all matched expectations. T21 persisted one final approval event, `APPROVED` status, and version 4 with no conflicting rejection event.

## Assessment readiness

**Ready for assessment submission.** There are no remaining demonstrated assessment-critical defects. The low/medium findings are future production-hardening items and do not invalidate the 24/24 verified assessment result.

No workflow, schema, or infrastructure change was made during this review.
