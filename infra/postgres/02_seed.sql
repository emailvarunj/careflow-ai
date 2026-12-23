-- Tenants
INSERT INTO core.tenants (tenant_id, name) VALUES
    ('TENANT_APEX', 'Apex Health Plan'),
    ('TENANT_BEACON', 'Beacon Care Network');

-- Members (100% synthetic)
INSERT INTO core.members (member_id, tenant_id, full_name, dob, plan_name, status) VALUES
    ('MEM-1001', 'TENANT_APEX', 'Aarav Sharma', '1985-04-12', 'Gold-PPO', 'ACTIVE'),
    ('MEM-1002', 'TENANT_APEX', 'Priya Nair', '1978-11-23', 'Silver-HMO', 'ACTIVE'),
    ('MEM-1003', 'TENANT_APEX', 'Daniel Brooks', '1991-07-04', 'Gold-PPO', 'ACTIVE'),
    ('MEM-1004', 'TENANT_APEX', 'Meera Kulkarni', '1969-02-18', 'Platinum-PPO', 'ACTIVE'),
    ('MEM-2001', 'TENANT_BEACON', 'Elena Rostova', '1982-09-30', 'Beacon-Select', 'ACTIVE'),
    ('MEM-2002', 'TENANT_BEACON', 'Marcus Vance', '1974-06-15', 'Beacon-Core', 'ACTIVE');

-- Providers
INSERT INTO core.providers (provider_id, tenant_id, provider_name, specialty, network_status, city) VALUES
    ('PRV-101', 'TENANT_APEX', 'Metro Imaging Center', 'Radiology', 'IN_NETWORK', 'Chicago'),
    ('PRV-102', 'TENANT_APEX', 'Summit Orthopedic Hospital', 'Orthopedics', 'IN_NETWORK', 'Chicago'),
    ('PRV-103', 'TENANT_APEX', 'Lakeside Primary Clinic', 'Internal Medicine', 'IN_NETWORK', 'Evanston'),
    ('PRV-104', 'TENANT_APEX', 'ClearView Diagnostics', 'Radiology', 'OUT_OF_NETWORK', 'Naperville'),
    ('PRV-201', 'TENANT_BEACON', 'Harbor Medical Center', 'Radiology', 'IN_NETWORK', 'Boston'),
    ('PRV-202', 'TENANT_BEACON', 'Charles River Surgical', 'Orthopedics', 'IN_NETWORK', 'Boston');

-- Claims (Apex Health Plan)
INSERT INTO core.claims
    (claim_id, tenant_id, member_id, provider_id, service_date, submitted_at, status, billed_amount, paid_amount, denial_code, denial_reason)
VALUES
    ('CLM-9041', 'TENANT_APEX', 'MEM-1001', 'PRV-103', '2026-10-05', '2026-10-06 10:15:00+00', 'PAID',    280.00,   240.00, NULL, NULL),
    ('CLM-9042', 'TENANT_APEX', 'MEM-1001', 'PRV-101', '2026-10-18', '2026-10-19 14:30:00+00', 'DENIED',  3200.00,  0.00,   'CO-197', 'Precertification/authorization/notification absent'),
    ('CLM-9043', 'TENANT_APEX', 'MEM-1002', 'PRV-101', '2026-10-22', '2026-10-23 09:00:00+00', 'DENIED',  2950.00,  0.00,   'CO-197', 'Precertification/authorization/notification absent'),
    ('CLM-9044', 'TENANT_APEX', 'MEM-1002', 'PRV-102', '2026-11-02', '2026-11-03 11:20:00+00', 'DENIED',  18500.00, 0.00,   'CO-50',  'Non-covered services: medical necessity criteria not met'),
    ('CLM-9045', 'TENANT_APEX', 'MEM-1003', 'PRV-103', '2026-11-10', '2026-11-11 08:45:00+00', 'PAID',    350.00,   310.00, NULL, NULL),
    ('CLM-9046', 'TENANT_APEX', 'MEM-1003', 'PRV-104', '2026-11-14', '2026-11-15 16:10:00+00', 'DENIED',  4100.00,  0.00,   'CO-16',  'Claim lacks information or has submission/billing error'),
    ('CLM-9047', 'TENANT_APEX', 'MEM-1004', 'PRV-101', '2026-11-20', '2026-11-21 12:00:00+00', 'PAID',    3100.00,  2790.00, NULL, NULL),
    ('CLM-9055', 'TENANT_APEX', 'MEM-1004', 'PRV-102', '2026-12-12', '2026-12-13 15:40:00+00', 'PENDING', 21000.00, 0.00,   NULL, NULL);

-- Claims (Beacon Care Network - isolated tenant)
INSERT INTO core.claims
    (claim_id, tenant_id, member_id, provider_id, service_date, submitted_at, status, billed_amount, paid_amount, denial_code, denial_reason)
VALUES
    ('CLM-8001', 'TENANT_BEACON', 'MEM-2001', 'PRV-201', '2026-11-05', '2026-11-06 09:30:00+00', 'PAID',    2800.00,  2520.00, NULL, NULL),
    ('CLM-8002', 'TENANT_BEACON', 'MEM-2002', 'PRV-202', '2026-11-19', '2026-11-20 13:15:00+00', 'DENIED',  19200.00, 0.00,   'CO-50',  'Non-covered services: medical necessity criteria not met'),
    ('CLM-8003', 'TENANT_BEACON', 'MEM-2001', 'PRV-202', '2026-12-10', '2026-12-11 10:00:00+00', 'PENDING', 1450.00,  0.00,   NULL, NULL);

-- Claim Lines (CPT Procedure Codes + ICD-10 Diagnosis Codes)
INSERT INTO core.claim_lines (tenant_id, claim_id, line_number, cpt_code, icd10_code, description, line_billed_amount) VALUES
    ('TENANT_APEX',   'CLM-9041', 1, '99214', 'G43.909', 'Established patient office visit, moderate complexity', 280.00),
    ('TENANT_APEX',   'CLM-9042', 1, '70553', 'G43.909', 'MRI Brain without and with contrast', 3200.00),
    ('TENANT_APEX',   'CLM-9043', 1, '70553', 'R51.9',   'MRI Brain without and with contrast', 2950.00),
    ('TENANT_APEX',   'CLM-9044', 1, '27447', 'M17.11',  'Total knee arthroplasty (replacement)', 18500.00),
    ('TENANT_APEX',   'CLM-9045', 1, '99214', 'M54.5',   'Established patient office visit for low back pain', 350.00),
    ('TENANT_APEX',   'CLM-9046', 1, '72148', 'M54.5',   'MRI Lumbar spine without contrast', 4100.00),
    ('TENANT_APEX',   'CLM-9047', 1, '70553', 'G43.909', 'MRI Brain without and with contrast (pre-authorized)', 3100.00),
    ('TENANT_APEX',   'CLM-9055', 1, '27447', 'M17.12',  'Total knee arthroplasty (replacement)', 21000.00),
    ('TENANT_BEACON', 'CLM-8001', 1, '70553', 'R51.9',   'MRI Brain without and with contrast', 2800.00),
    ('TENANT_BEACON', 'CLM-8002', 1, '27447', 'M17.11',  'Total knee arthroplasty (replacement)', 19200.00),
    ('TENANT_BEACON', 'CLM-8003', 1, '72148', 'M54.5',   'MRI Lumbar spine without contrast', 1450.00);

-- Existing Appeals
INSERT INTO core.appeals (appeal_id, tenant_id, claim_id, reason, priority, status, created_by) VALUES
    ('APL-5001', 'TENANT_APEX',   'CLM-9044', 'Provider submitted 8 weeks of physical therapy notes proving conservative care failed.', 'STANDARD', 'UNDER_REVIEW', 'agent_riya'),
    ('APL-6001', 'TENANT_BEACON', 'CLM-8002', 'Urgent surgical necessity letter attached from orthopedic specialist.', 'EXPEDITED', 'OPEN', 'agent_sam');