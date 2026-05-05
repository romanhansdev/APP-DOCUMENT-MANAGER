# Document Manager

`Document Manager` quedó preparado para evolucionar desde una app Flutter local a una plataforma `SaaS modular offline-first` con sincronización centralizada.

## Resumen

La arquitectura base que dejamos montada usa:

- `Flutter` como cliente para `Android`, `iOS`, `macOS` y `Web`
- `SQLite/Drift` como base local en cada dispositivo
- `NestJS` como backend intermedio
- `PostgreSQL` como base de datos central
- `MinIO/S3` para fotos, PDFs y adjuntos
- sincronización bidireccional con control de conflictos

## Objetivo de esta fase

Esta fase no migra todavía todos los módulos productivos, pero sí deja lista la infraestructura base para hacerlo sin rehacer el proyecto después.

Lo que se montó:

- backend `NestJS` inicial
- `docker-compose` para entorno local
- esquema inicial `PostgreSQL`
- estructura base de sincronización en Flutter
- documentación de arquitectura y modelo de datos

## Arquitectura general

```text
Flutter App
  ├─ UI / módulos
  ├─ SQLite / Drift
  ├─ Outbox local
  └─ Sync service
          │
          ▼
NestJS API
  ├─ Auth
  ├─ Tenants / Users / Roles
  ├─ Sync Push / Pull
  ├─ Files
  └─ Audit / Conflict handling
          │
          ▼
PostgreSQL Central + MinIO/S3
```

## Estructura del repo

```text
document_manager/
  backend/
    database/init/
    src/
      common/
      config/
      database/
      modules/
        auth/
        files/
        health/
        sync/
        tenants/
        users/
  docs/
    architecture/
  lib/
    core/
      config/
      network/
      sync/
    local_db/
    modules/
      shared/
    calidad/
    rr_hh/
    prevencion/
```

## Qué hicimos

### 1. Backend base con NestJS

Se creó la carpeta [backend](/Users/hansroman/Desktop/App-Flutter/document_manager/backend) con:

- [package.json](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/package.json)
- [tsconfig.json](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/tsconfig.json)
- [nest-cli.json](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/nest-cli.json)
- [src/main.ts](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/src/main.ts)
- [src/app.module.ts](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/src/app.module.ts)

Módulos iniciales:

- `health`
- `auth`
- `tenants`
- `users`
- `files`
- `sync`

### 2. Configuración del entorno

Se agregó:

- [backend/.env.example](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/.env.example)

Variables incluidas:

- puerto del backend
- URL de PostgreSQL
- secretos JWT
- configuración de storage

### 3. Base de datos PostgreSQL

Se creó el esquema inicial en:

- [backend/database/init/001_initial_schema.sql](/Users/hansroman/Desktop/App-Flutter/document_manager/backend/database/init/001_initial_schema.sql)

Incluye tablas para:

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
- `sync_cursors`
- `change_log`
- `conflict_queue`
- `audit_events`
- `projects`
- `project_units`
- `unit_levels`
- `tasks`
- `task_updates`
- `daily_logs`
- `progress_measurements`
- `employees`
- `contracts`
- `employee_documents`
- `safety_observations`
- `risk_assessments`
- `inspections`
- `corrective_actions`
- `warehouses`
- `inventory_items`
- `stock_movements`
- `documents`
- `photos`
- `attachments`
- `attachment_links`

### 4. Infraestructura local con Docker

Se creó:

- [docker-compose.yml](/Users/hansroman/Desktop/App-Flutter/document_manager/docker-compose.yml)

Servicios definidos:

- `postgres`
- `pgadmin`
- `minio`

### 5. Base offline-first en Flutter

Se agregaron carpetas y contratos base en Flutter:

- [lib/core/config/app_environment.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/config/app_environment.dart)
- [lib/core/network/api_client.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/network/api_client.dart)
- [lib/core/sync/models/sync_metadata.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/sync/models/sync_metadata.dart)
- [lib/core/sync/models/sync_operation.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/sync/models/sync_operation.dart)
- [lib/core/sync/models/sync_conflict.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/sync/models/sync_conflict.dart)
- [lib/core/sync/services/conflict_resolver.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/sync/services/conflict_resolver.dart)
- [lib/core/sync/services/sync_service.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/core/sync/services/sync_service.dart)
- [lib/local_db/local_database.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/local_db/local_database.dart)
- [lib/modules/shared/domain/entities/sync_entity.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/modules/shared/domain/entities/sync_entity.dart)
- [lib/modules/shared/data/local/local_store.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/modules/shared/data/local/local_store.dart)
- [lib/modules/shared/data/remote/remote_data_source.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/modules/shared/data/remote/remote_data_source.dart)
- [lib/modules/shared/data/repositories/offline_first_repository.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/modules/shared/data/repositories/offline_first_repository.dart)
- [lib/modules/shared/application/sync_bootstrap_use_case.dart](/Users/hansroman/Desktop/App-Flutter/document_manager/lib/modules/shared/application/sync_bootstrap_use_case.dart)

## Estrategia offline-first

### Escritura local

La app debe:

1. guardar primero en base local
2. actualizar la UI desde local
3. registrar la operación en una `outbox`

### Push

Cuando vuelva internet:

1. la app toma operaciones pendientes
2. llama `POST /sync/push`
3. el backend valida y guarda en PostgreSQL
4. el backend registra en `change_log`

### Pull

Luego:

1. la app manda su cursor
2. llama `GET /sync/pull`
3. recibe cambios nuevos
4. actualiza SQLite
5. actualiza el cursor local

## Control de conflictos

La base que dejamos considera:

- `UUID` por entidad
- `version` por fila
- `deleted_at` para borrado lógico
- `change_log` para trazabilidad
- `conflict_queue` para conflictos detectados

Estrategias previstas:

- `server_wins`
- `client_wins`
- `manual_review`

## Estado actual

Ya quedó listo:

- diseño de arquitectura
- estructura del backend
- estructura inicial Flutter para sync
- esquema PostgreSQL
- base de Docker local

Todavía no quedó implementado:

- autenticación real
- conexión real del backend a PostgreSQL
- storage real con subida de archivos
- base local `Drift` definitiva
- migración de los módulos actuales a repositorios offline-first

## Cómo levantarlo después

### Backend

Cuando instales `Node.js 20+`:

```bash
cd backend
npm install
npm run start:dev
```

### Base de datos y storage

Desde la raíz del proyecto:

```bash
docker compose up -d
```

## Guías relacionadas

- [Arquitectura offline-first](docs/architecture/offline_first_architecture.md)
- [Modelo de datos PostgreSQL](docs/architecture/postgresql_data_model.md)
- [README del backend](backend/README.md)

## Próxima fase recomendada

El siguiente paso más sano es migrar primero el núcleo común:

1. `auth`
2. `tenants`
3. `users`
4. `projects`
5. `project_units`

Después de eso ya conviene conectar:

- `Calidad`
- `RR.HH`
- `Prevención`
- `Bodega`

## Nota importante

En esta máquina, al momento de montar esta base, no estaban disponibles `node` ni `npm`, así que el backend quedó estructurado pero no ejecutado todavía. La capa Flutter nueva sí quedó validada con `flutter analyze`.
