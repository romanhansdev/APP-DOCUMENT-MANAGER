ALTER TABLE employees
  ADD COLUMN IF NOT EXISTS rut TEXT,
  ADD COLUMN IF NOT EXISTS full_name TEXT;

CREATE INDEX IF NOT EXISTS idx_employees_tenant_terminated
  ON employees (tenant_id, terminated_at, id)
  WHERE deleted_at IS NULL AND status = 'finiquitado';

CREATE INDEX IF NOT EXISTS idx_employee_documents_finiquito
  ON employee_documents (tenant_id, employee_id, uploaded_at)
  WHERE deleted_at IS NULL AND document_type = 'finiquito';

CREATE INDEX IF NOT EXISTS idx_employee_terminations_uploaded_document
  ON employee_terminations (tenant_id, employee_id, uploaded_document_id)
  WHERE deleted_at IS NULL AND status = 'uploaded';

CREATE OR REPLACE VIEW rrhh_terminated_worker_documentation AS
SELECT
  e.tenant_id,
  e.id AS employee_id,
  e.rut,
  e.full_name,
  e.company_name,
  e.project_name,
  e.hired_at,
  e.terminated_at,
  t.id AS termination_id,
  t.reason AS termination_reason,
  t.scheduled_for AS termination_scheduled_for,
  t.uploaded_at AS termination_uploaded_at,
  d.id AS finiquito_document_id,
  d.file_name AS finiquito_file_name,
  d.mime_type AS finiquito_mime_type,
  d.size_bytes AS finiquito_size_bytes,
  d.storage_key AS finiquito_storage_key,
  COALESCE(doc_counts.total_documents, 0) AS total_documents
FROM employees e
LEFT JOIN employee_terminations t
  ON t.tenant_id = e.tenant_id
  AND t.employee_id = e.id
  AND t.deleted_at IS NULL
  AND t.status = 'uploaded'
LEFT JOIN employee_documents d
  ON d.tenant_id = e.tenant_id
  AND d.id = t.uploaded_document_id
  AND d.deleted_at IS NULL
  AND d.document_type = 'finiquito'
LEFT JOIN (
  SELECT
    tenant_id,
    employee_id,
    COUNT(*) AS total_documents
  FROM employee_documents
  WHERE deleted_at IS NULL
  GROUP BY tenant_id, employee_id
) doc_counts
  ON doc_counts.tenant_id = e.tenant_id
  AND doc_counts.employee_id = e.id
WHERE e.deleted_at IS NULL
  AND e.status = 'finiquitado';
