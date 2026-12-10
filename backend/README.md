# Backend NestJS

Esta carpeta deja preparado el backend intermedio de `Document Manager` con enfoque:

- `NestJS`
- `PostgreSQL`
- multiempresa
- sync offline-first
- auditoría
- archivos en storage externo

## Módulos base

- `auth`
- `tenants`
- `users`
- `sync`
- `files`
- `health`
- `rrhh/documentation`

## RRHH / Documentación de trabajadores

Endpoints preparados para conectar la pantalla Flutter de documentación:

- `GET /api/rrhh/documentation/workers?tenantId=...&filter=finiquitados`
- `GET /api/rrhh/documentation/summary?tenantId=...`
- `GET /api/rrhh/documentation/export-manifest?tenantId=...&filter=con_anexos`
- `POST /api/rrhh/documentation/workers/:workerId/documents`
- `POST /api/rrhh/documentation/workers/:workerId/termination/request`
- `POST /api/rrhh/documentation/workers/:workerId/termination/file`
- `GET /api/rrhh/documentation/audit?tenantId=...`

Filtros soportados:

- `todos`
- `finiquitados`
- `finiquitos_en_proceso`
- `por_finiquitar`
- `con_anexos`
- `con_documentos`

Controles incluidos en esta etapa:

- DTOs con `class-validator`
- whitelist global y rechazo de campos no permitidos
- validación de UUID en rutas y tenant
- aislamiento por `tenantId`
- allowlist de MIME: PDF, JPG y PNG
- límite lógico de archivo: 25 MB
- nombres de archivo y storage keys sin path traversal
- auditoría de carga documental y finiquitos
- manifiesto de exportación sin exponer rutas locales
- CORS configurable y `x-powered-by` deshabilitado

Pendiente antes de producción:

- JWT real y guards por rol/permiso
- rate limiting por IP/usuario
- antivirus o sandbox de archivos
- storage firmado tipo S3/MinIO con URLs temporales
- conexión real a PostgreSQL en `DatabaseModule`
- migración controlada por pipeline
- pruebas e2e contra base de datos

## Instalación local

1. Instala `Node.js 20+`
2. Desde la raíz del repo ejecuta:

```bash
pnpm --dir backend install
pnpm --dir backend start:dev
```

## Variables de entorno

Usa [`.env.example`](./.env.example) como base.

## Base de datos

Levanta los servicios desde la raíz del repo:

```bash
docker compose up -d
```

El esquema inicial queda en:

- [001_initial_schema.sql](/Users/hansroman/Desktop/App-Flutter/Documet manager web/backend/database/init/001_initial_schema.sql)

Migraciones adicionales:

- [002_avance_plano_postgresql.sql](./database/migrations/002_avance_plano_postgresql.sql)
- [003_rrhh_documentation.sql](./database/migrations/003_rrhh_documentation.sql)
- [004_rrhh_terminated_worker_documentation.sql](./database/migrations/004_rrhh_terminated_worker_documentation.sql)

El alcance acordado para el primer release productivo está documentado en:

- [production_phase_0.md](../docs/production_phase_0.md)

## Validación del backend

Antes de subir cambios de backend a `main`, corre esta suite desde la raíz del repo:

```bash
CI=true pnpm --dir backend peers check
CI=true pnpm --dir backend lint
CI=true pnpm --dir backend build
CI=true pnpm --dir backend test
CI=true pnpm --dir backend audit --audit-level moderate
```

Para validar migraciones con Docker/PostgreSQL:

```bash
docker compose up -d postgres
docker exec document_manager_postgres createdb -U admin document_manager_validation
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /docker-entrypoint-initdb.d/001_initial_schema.sql
docker cp backend/database/migrations/002_avance_plano_postgresql.sql document_manager_postgres:/tmp/002_avance_plano_postgresql.sql
docker cp backend/database/migrations/003_rrhh_documentation.sql document_manager_postgres:/tmp/003_rrhh_documentation.sql
docker cp backend/database/migrations/004_rrhh_terminated_worker_documentation.sql document_manager_postgres:/tmp/004_rrhh_terminated_worker_documentation.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/002_avance_plano_postgresql.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/003_rrhh_documentation.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/004_rrhh_terminated_worker_documentation.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/002_avance_plano_postgresql.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/003_rrhh_documentation.sql
docker exec document_manager_postgres psql -v ON_ERROR_STOP=1 -U admin -d document_manager_validation -f /tmp/004_rrhh_terminated_worker_documentation.sql
```

La segunda ejecución confirma que las migraciones son idempotentes y pueden
reintentarse sin romper el despliegue.
