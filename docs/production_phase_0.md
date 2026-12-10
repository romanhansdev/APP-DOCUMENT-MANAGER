# Fase 0: base para producción

## Objetivo del primer release

El primer release productivo debe completar un flujo vertical pequeño y
verificable:

1. Una empresa y un administrador se crean mediante un seed controlado.
2. El administrador inicia sesión contra PostgreSQL.
3. La API emite y renueva tokens revocables.
4. El usuario consulta proyectos, planos, departamentos y partidas de su empresa.
5. El usuario registra avances y estos persisten después de reiniciar la API.
6. Flutter consume estos endpoints sin recurrir silenciosamente a datos demo.

Quedan fuera de este primer release:

- sincronización offline-first;
- migración completa de todos los módulos de RR.HH. y Prevención;
- publicación en tiendas móviles;
- automatización CI/CD del despliegue;
- almacenamiento documental completo en MinIO.

Estas capacidades se incorporarán después de estabilizar autenticación,
persistencia multiempresa y el flujo de avance.

## Decisiones de base

- PostgreSQL es la única base central.
- Los identificadores persistentes son UUID.
- Toda entidad de negocio incluye `tenant_id`.
- El tenant efectivo se obtiene de la sesión autenticada; no se confía
  únicamente en un `tenantId` enviado por el cliente.
- Las migraciones SQL son idempotentes y se ejecutan de forma controlada.
- Prisma se incorporará sobre el esquema existente mediante introspección;
  no se usará `db push` contra producción.
- Los errores de conectividad no deben activar datos demo silenciosamente en
  builds de producción.

## Validación inicial

Desde la raíz:

```bash
CI=true pnpm --dir backend install --frozen-lockfile
CI=true pnpm --dir backend lint
CI=true pnpm --dir backend build
CI=true pnpm --dir backend test
```

Las migraciones se deben validar en una base PostgreSQL desechable ejecutando,
en orden:

1. `backend/database/init/001_initial_schema.sql`
2. `backend/database/migrations/002_avance_plano_postgresql.sql`
3. `backend/database/migrations/003_rrhh_documentation.sql`
4. `backend/database/migrations/004_rrhh_terminated_worker_documentation.sql`

Cada migración debe poder ejecutarse nuevamente sin errores.
