CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'employee_status') THEN
    CREATE TYPE employee_status AS ENUM (
      'vigente',
      'finiquito_en_proceso',
      'por_finiquitar',
      'finiquitado',
      'vencido'
    );
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'employee_document_type') THEN
    CREATE TYPE employee_document_type AS ENUM (
      'antecedente',
      'documento_personal',
      'documento_laboral',
      'certificado',
      'contrato',
      'anexo',
      'finiquito',
      'otro'
    );
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'termination_status') THEN
    CREATE TYPE termination_status AS ENUM (
      'requested',
      'uploaded',
      'cancelled'
    );
  END IF;
END $$;

ALTER TABLE employees
  ADD COLUMN IF NOT EXISTS company_name TEXT,
  ADD COLUMN IF NOT EXISTS project_name TEXT,
  ADD COLUMN IF NOT EXISTS hired_at DATE,
  ADD COLUMN IF NOT EXISTS terminated_at DATE;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'employees'
      AND column_name = 'status'
      AND udt_name <> 'employee_status'
  ) THEN
    ALTER TABLE employees
      ALTER COLUMN status DROP DEFAULT;

    ALTER TABLE employees
      ALTER COLUMN status TYPE employee_status
      USING CASE status
        WHEN 'active' THEN 'vigente'::employee_status
        WHEN 'inactive' THEN 'vencido'::employee_status
        ELSE 'vigente'::employee_status
      END;
  END IF;
END $$;

ALTER TABLE employees
  ALTER COLUMN status SET DEFAULT 'vigente'::employee_status;

ALTER TABLE contracts
  ADD COLUMN IF NOT EXISTS is_annex BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS file_storage_key TEXT;

ALTER TABLE employee_documents
  ADD COLUMN IF NOT EXISTS file_name TEXT,
  ADD COLUMN IF NOT EXISTS mime_type TEXT,
  ADD COLUMN IF NOT EXISTS size_bytes BIGINT,
  ADD COLUMN IF NOT EXISTS storage_key TEXT,
  ADD COLUMN IF NOT EXISTS description TEXT,
  ADD COLUMN IF NOT EXISTS uploaded_by UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'employee_documents'
      AND column_name = 'document_type'
      AND udt_name <> 'employee_document_type'
  ) THEN
    ALTER TABLE employee_documents
      ALTER COLUMN document_type TYPE employee_document_type
      USING CASE document_type
        WHEN 'Antecedente' THEN 'antecedente'::employee_document_type
        WHEN 'Documento personal' THEN 'documento_personal'::employee_document_type
        WHEN 'Documento laboral' THEN 'documento_laboral'::employee_document_type
        WHEN 'Certificado' THEN 'certificado'::employee_document_type
        WHEN 'Finiquito' THEN 'finiquito'::employee_document_type
        ELSE 'otro'::employee_document_type
      END;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS employee_terminations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  employee_id UUID NOT NULL REFERENCES employees(id),
  status termination_status NOT NULL DEFAULT 'requested',
  reason TEXT NOT NULL,
  scheduled_for DATE NOT NULL,
  requested_by UUID REFERENCES users(id),
  requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  uploaded_document_id UUID REFERENCES employee_documents(id),
  uploaded_by UUID REFERENCES users(id),
  uploaded_at TIMESTAMPTZ,
  cancelled_at TIMESTAMPTZ,
  version BIGINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_employee_terminations_open
  ON employee_terminations (tenant_id, employee_id)
  WHERE deleted_at IS NULL AND status IN ('requested', 'uploaded');

CREATE INDEX IF NOT EXISTS idx_employees_tenant_status
  ON employees (tenant_id, status)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_employees_tenant_rut
  ON employees (tenant_id, rut)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_contracts_employee_annex
  ON contracts (tenant_id, employee_id, is_annex)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_employee_documents_employee_type
  ON employee_documents (tenant_id, employee_id, document_type)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_employee_terminations_tenant_status
  ON employee_terminations (tenant_id, status)
  WHERE deleted_at IS NULL;
