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

