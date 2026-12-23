-- Enable pgvector for Week 2 policy embeddings
CREATE EXTENSION IF NOT EXISTS vector;

CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS rag;

-- 1. Tenants (Health Plans)
CREATE TABLE core.tenants (
    tenant_id VARCHAR(32) PRIMARY KEY,
    name TEXT NOT NULL,
    default_currency VARCHAR(8) NOT NULL DEFAULT 'USD',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE core.tenants IS 'Health plan organizations (tenants) isolated by tenant_id.';

-- 2. Members (Insured Patients - synthetic data with PII fields for future masking)
CREATE TABLE core.members (
    member_id VARCHAR(32) PRIMARY KEY,
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    full_name TEXT NOT NULL,
    dob DATE NOT NULL,
    plan_name VARCHAR(64) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE'))
);
CREATE INDEX idx_members_tenant ON core.members(tenant_id);
COMMENT ON TABLE core.members IS 'Insured health plan members. Contains synthetic PHI (full_name, dob).';
COMMENT ON COLUMN core.members.plan_name IS 'Benefit tier such as Gold-PPO, Silver-HMO, or Beacon-Select.';

-- 3. Providers (Hospitals & Clinics)
CREATE TABLE core.providers (
    provider_id VARCHAR(32) PRIMARY KEY,
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    provider_name TEXT NOT NULL,
    specialty VARCHAR(64) NOT NULL,
    network_status VARCHAR(20) NOT NULL CHECK (network_status IN ('IN_NETWORK', 'OUT_OF_NETWORK')),
    city VARCHAR(64) NOT NULL
);
CREATE INDEX idx_providers_tenant ON core.providers(tenant_id);
COMMENT ON TABLE core.providers IS 'Healthcare facilities and physicians submitting claims.';

-- 4. Claims (Header-level financial & adjudication status)
CREATE TABLE core.claims (
    claim_id VARCHAR(32) PRIMARY KEY,
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    member_id VARCHAR(32) NOT NULL REFERENCES core.members(member_id),
    provider_id VARCHAR(32) NOT NULL REFERENCES core.providers(provider_id),
    service_date DATE NOT NULL,
    submitted_at TIMESTAMPTZ NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('PAID', 'DENIED', 'PENDING', 'CANCELLED')),
    billed_amount NUMERIC(10, 2) NOT NULL CHECK (billed_amount >= 0),
    paid_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (paid_amount >= 0),
    denial_code VARCHAR(16),
    denial_reason TEXT
);
CREATE INDEX idx_claims_tenant_status ON core.claims(tenant_id, status);
CREATE INDEX idx_claims_tenant_date ON core.claims(tenant_id, service_date);
COMMENT ON TABLE core.claims IS 'Medical claim headers tracking billed vs paid amounts and denial codes.';
COMMENT ON COLUMN core.claims.denial_code IS 'Standard CARC denial code (e.g., CO-197, CO-50, CO-16); NULL when PAID or PENDING.';

-- 5. Claim Lines (Procedure CPT and Diagnosis ICD-10 details)
CREATE TABLE core.claim_lines (
    line_id SERIAL PRIMARY KEY,
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    claim_id VARCHAR(32) NOT NULL REFERENCES core.claims(claim_id),
    line_number INT NOT NULL,
    cpt_code VARCHAR(16) NOT NULL,
    icd10_code VARCHAR(16) NOT NULL,
    description TEXT NOT NULL,
    line_billed_amount NUMERIC(10, 2) NOT NULL CHECK (line_billed_amount >= 0),
    UNIQUE (claim_id, line_number)
);
CREATE INDEX idx_claim_lines_tenant_claim ON core.claim_lines(tenant_id, claim_id);
CREATE INDEX idx_claim_lines_cpt ON core.claim_lines(tenant_id, cpt_code);
COMMENT ON TABLE core.claim_lines IS 'Individual procedure (CPT) and diagnosis (ICD-10) line items belonging to a claim.';

-- 6. Appeals (Transactional support workflow table)
CREATE TABLE core.appeals (
    appeal_id VARCHAR(32) PRIMARY KEY,
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    claim_id VARCHAR(32) NOT NULL REFERENCES core.claims(claim_id),
    reason TEXT NOT NULL,
    priority VARCHAR(16) NOT NULL DEFAULT 'STANDARD' CHECK (priority IN ('STANDARD', 'EXPEDITED')),
    status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'UNDER_REVIEW', 'APPROVED', 'REJECTED')),
    created_by VARCHAR(64) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_appeals_tenant_claim ON core.appeals(tenant_id, claim_id);
COMMENT ON TABLE core.appeals IS 'Member or provider appeal tickets opened against denied claims.';

-- 7. Idempotency Store (Protects Java write APIs & future AI agent retries)
CREATE TABLE core.idempotency_keys (
    tenant_id VARCHAR(32) NOT NULL REFERENCES core.tenants(tenant_id),
    idempotency_key VARCHAR(128) NOT NULL,
    endpoint VARCHAR(128) NOT NULL,
    response_status INT NOT NULL,
    response_body JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (tenant_id, idempotency_key)
);

-- Dedicated Read-Only Role for future NL2SQL queries (defense-in-depth)
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'ai_readonly') THEN
        CREATE ROLE ai_readonly LOGIN PASSWORD 'careflow_ro';
    END IF;
END $$;

GRANT USAGE ON SCHEMA core TO ai_readonly;
GRANT SELECT ON
    core.tenants,
    core.members,
    core.providers,
    core.claims,
    core.claim_lines,
    core.appeals
TO ai_readonly;
-- Intentionally NO access to core.idempotency_keys and NO INSERT/UPDATE/DELETE anywhere.