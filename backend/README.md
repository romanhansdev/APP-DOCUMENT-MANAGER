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

## Cuando instales Node.js

1. Instala `Node.js 20+`
2. Entra a `backend/`
3. Ejecuta:

```bash
npm install
npm run start:dev
```

## Variables de entorno

Usa [`.env.example`](./.env.example) como base.

## Base de datos

Levanta los servicios desde la raíz del repo:

```bash
docker compose up -d
```

El esquema inicial queda en:

- [001_initial_schema.sql](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/database/init/001_initial_schema.sql)
