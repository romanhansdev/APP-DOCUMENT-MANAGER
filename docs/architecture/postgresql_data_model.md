# Modelo de Datos PostgreSQL

## Principios

- una base central para todas las empresas
- aislamiento lógico por `tenant_id`
- `UUID` en entidades sincronizables
- borrado lógico con `deleted_at`
- versionado por fila con `version`
- trazabilidad con `change_log` y `audit_events`

## Núcleo SaaS

- `tenants`
- `modules_catalog`
- `tenant_modules`
- `users`
- `roles`
- `permissions`
- `role_permissions`
- `user_tenant_roles`
- `devices`
- `sessions`

## Sincronización

- `sync_cursors`
- `change_log`
- `conflict_queue`
- `audit_events`

## RR.HH

- `employees`
- `employee_documents`
- `contracts`

## Prevención

- `safety_observations`
- `risk_assessments`
- `inspections`
- `corrective_actions`

## Bodega

- `warehouses`
- `inventory_items`
- `stock_movements`

## Avance de Obra

- `projects`
- `project_units`
- `unit_levels`
- `tasks`
- `task_updates`
- `daily_logs`
- `progress_measurements`

## Documentos y Multimedia

- `documents`
- `photos`
- `attachments`
- `attachment_links`

## Campos base de sincronización

Todas las tablas de negocio que viajen entre móvil y servidor deben considerar:

- `id UUID`
- `tenant_id UUID`
- `version BIGINT`
- `created_at TIMESTAMPTZ`
- `updated_at TIMESTAMPTZ`
- `deleted_at TIMESTAMPTZ`
- `last_modified_by UUID`
- `last_modified_device_id UUID`
- `client_updated_at TIMESTAMPTZ`
- `server_updated_at TIMESTAMPTZ`
- `sync_status` solo local

