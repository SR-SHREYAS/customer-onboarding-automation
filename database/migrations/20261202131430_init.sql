
-- migrate:up

CREATE TABLE applications (
    application_id VARCHAR(64) PRIMARY KEY,
    customer_name VARCHAR(150) NOT NULL,
    email VARCHAR(254) NOT NULL,
    mobile VARCHAR(20) NOT NULL,

    customer_type VARCHAR(20) NOT NULL
        CHECK (customer_type IN ('INDIVIDUAL', 'BUSINESS')),

    pan_number VARCHAR(10) NOT NULL,
    requested_product VARCHAR(100) NOT NULL,

    documents JSONB NOT NULL DEFAULT '[]',
    missing_documents JSONB NOT NULL DEFAULT '[]',

    high_risk_flag BOOLEAN NOT NULL DEFAULT FALSE,

    risk_level VARCHAR(10)
        CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH')),

    status VARCHAR(30) NOT NULL DEFAULT 'SUBMITTED'
        CHECK (status IN (
            'SUBMITTED',
            'UNDER_VERIFICATION',
            'INCOMPLETE',
            'PENDING_APPROVAL',
            'SENT_BACK_FOR_CORRECTION',
            'APPROVED',
            'REJECTED'
        )),

    required_approvals JSONB NOT NULL DEFAULT '[]',
    completed_approvals JSONB NOT NULL DEFAULT '[]',

    current_approver VARCHAR(30)
        CHECK (current_approver IN (
            'OPERATIONS_EXECUTIVE',
            'OPERATIONS_MANAGER',
            'COMPLIANCE_OFFICER'
        )),

    decision_reason TEXT,

    version INTEGER NOT NULL DEFAULT 1
        CHECK (version > 0),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (jsonb_typeof(documents) = 'array'),
    CHECK (jsonb_typeof(missing_documents) = 'array'),
    CHECK (jsonb_typeof(required_approvals) = 'array'),
    CHECK (jsonb_typeof(completed_approvals) = 'array')
);

CREATE TABLE application_events (
    event_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    application_id VARCHAR(64) NOT NULL
        REFERENCES applications(application_id),

    event_type VARCHAR(50) NOT NULL,
    previous_status VARCHAR(30),
    new_status VARCHAR(30),

    actor VARCHAR(100) NOT NULL DEFAULT 'SYSTEM',
    details JSONB NOT NULL DEFAULT '{}',

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_applications_status
    ON applications(status);

CREATE INDEX idx_application_events_history
    ON application_events(application_id, event_id);


-- migrate:down

DROP TABLE application_events;
DROP TABLE applications;
