CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE UNIQUE INDEX IF NOT EXISTS uq_projects_tenant_id
  ON projects (tenant_id, id);

CREATE TABLE IF NOT EXISTS planos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  project_id UUID NOT NULL,
  floor INTEGER NOT NULL,
  name TEXT NOT NULL,
  image_storage_key TEXT NOT NULL,
  version BIGINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  last_modified_by UUID REFERENCES users(id),
  last_modified_device_id UUID REFERENCES devices(id),
  client_updated_at TIMESTAMPTZ,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  FOREIGN KEY (tenant_id, project_id) REFERENCES projects(tenant_id, id),
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, project_id, floor, name)
);

CREATE TABLE IF NOT EXISTS partidas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  project_id UUID NOT NULL,
  name TEXT NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  version BIGINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  last_modified_by UUID REFERENCES users(id),
  last_modified_device_id UUID REFERENCES devices(id),
  client_updated_at TIMESTAMPTZ,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (end_date >= start_date),
  FOREIGN KEY (tenant_id, project_id) REFERENCES projects(tenant_id, id),
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, project_id, name)
);

CREATE TABLE IF NOT EXISTS departamentos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  plan_id UUID NOT NULL,
  unit_code TEXT NOT NULL,
  polygon JSONB NOT NULL DEFAULT '[]'::JSONB,
  version BIGINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  last_modified_by UUID REFERENCES users(id),
  last_modified_device_id UUID REFERENCES devices(id),
  client_updated_at TIMESTAMPTZ,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (jsonb_typeof(polygon) = 'array'),
  FOREIGN KEY (tenant_id, plan_id) REFERENCES planos(tenant_id, id),
  UNIQUE (tenant_id, id),
  UNIQUE (tenant_id, plan_id, unit_code)
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_type
    WHERE typname = 'avance_estado'
  ) THEN
    CREATE TYPE avance_estado AS ENUM (
      'sin_datos',
      'por_hacer',
      'en_proceso',
      'realizado'
    );
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS avance_partidas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  department_id UUID NOT NULL,
  task_id UUID NOT NULL,
  status avance_estado NOT NULL DEFAULT 'sin_datos',
  observation TEXT,
  version BIGINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  last_modified_by UUID REFERENCES users(id),
  last_modified_device_id UUID REFERENCES devices(id),
  client_updated_at TIMESTAMPTZ,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  FOREIGN KEY (tenant_id, department_id)
    REFERENCES departamentos(tenant_id, id),
  FOREIGN KEY (tenant_id, task_id) REFERENCES partidas(tenant_id, id),
  UNIQUE (tenant_id, department_id, task_id)
);

CREATE INDEX IF NOT EXISTS idx_planos_tenant_project
  ON planos (tenant_id, project_id, floor)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_partidas_tenant_project
  ON partidas (tenant_id, project_id, start_date)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_departamentos_tenant_plan
  ON departamentos (tenant_id, plan_id)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_avance_partidas_tenant_department
  ON avance_partidas (tenant_id, department_id)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_avance_partidas_tenant_task_status
  ON avance_partidas (tenant_id, task_id, status)
  WHERE deleted_at IS NULL;
