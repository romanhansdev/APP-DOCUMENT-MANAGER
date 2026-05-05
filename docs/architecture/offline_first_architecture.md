# Arquitectura Offline-First

## Objetivo

Permitir que `Document Manager` opere sin internet en `Android`, `iOS` y `macOS`, manteniendo una base centralizada en `PostgreSQL` y sincronización automática cuando regrese la conexión.

## Capas

### Cliente Flutter

- UI y flujos de negocio
- base local en el dispositivo
- cola local de cambios (`outbox`)
- lectura siempre desde almacenamiento local
- sincronización en segundo plano

### Base local

- `SQLite` con `Drift`
- tablas espejo de negocio
- tabla de cambios pendientes
- tabla de conflictos
- tabla de cursores de sincronización

### Backend NestJS

- autenticación y autorización
- lógica multiempresa
- validación de integridad
- sync `push/pull`
- resolución inicial de conflictos
- auditoría y trazabilidad

### PostgreSQL

- fuente central de verdad
- datos multiempresa
- historial de cambios
- auditoría de acciones

### Storage

- fotos
- PDFs
- documentos adjuntos

Se recomienda `MinIO` en desarrollo y `S3` en producción.

## Flujo de sincronización

### 1. Escritura offline

1. El usuario modifica datos en la app.
2. Flutter guarda en SQLite.
3. Se genera un registro en la `outbox`.
4. La UI se actualiza desde la base local.

### 2. Push

1. La app detecta internet.
2. Toma un lote de cambios pendientes.
3. Llama a `POST /sync/push`.
4. El backend valida permisos, versiones y consistencia.
5. Guarda en PostgreSQL.
6. Registra cada cambio en `change_log`.

### 3. Pull

1. La app envía su cursor local.
2. Llama a `GET /sync/pull`.
3. El backend entrega solo deltas nuevos.
4. Flutter actualiza SQLite.
5. Se actualizan cursores y estados locales.

## Estrategia de conflictos

### Tipos

- `last_write_wins` para catálogos simples
- `append_only` para comentarios, observaciones, fotos y bitácoras
- `optimistic_locking` para entidades operativas editables
- `manual_review` para estados críticos y aprobaciones

### Reglas iniciales

- todas las entidades sincronizables usan `UUID`
- todas llevan `version`
- todas usan `deleted_at` para borrado lógico
- el backend detecta conflicto si `client_version` es menor a `server_version`

## Endpoints clave

- `POST /auth/login`
- `POST /auth/refresh`
- `GET /sync/bootstrap`
- `POST /sync/push`
- `GET /sync/pull`
- `POST /sync/conflicts/:id/resolve`

## Orden recomendado de implementación

1. `tenants`, `users`, `roles`, `devices`
2. `projects`, `project_units`, `documents`, `photos`
3. `rrhh`
4. `prevencion`
5. `bodega`
6. `avance de obra`

