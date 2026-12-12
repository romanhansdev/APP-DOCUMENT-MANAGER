# Llevar el backend a Supabase

Supabase guarda **la base de datos (PostgreSQL)** y **los archivos (Storage)**.
La API (NestJS) es un proceso Node que Supabase no ejecuta: corre en un contenedor
aparte (Render, Railway, Fly.io, Cloud Run o un VPS) con el `Dockerfile` de esta carpeta,
y se conecta a Supabase por variables de entorno.

```
App Flutter ──HTTPS──> API NestJS (contenedor) ──TLS──> Supabase Postgres (esquema dm, RLS)
                                    └──────────HTTPS──> Supabase Storage (bucket privado)
```

La app nunca habla directo con Supabase: no lleva claves de Supabase. Todo pasa por la API,
que valida permisos por módulo y obra, versiones, reglas de negocio y la huella SHA-256 de cada archivo.

## 1. Crear el proyecto

1. Nuevo proyecto en supabase.com, región **South America (São Paulo)**.
2. Guardar la contraseña de la base (la pide una sola vez).

## 2. Base de datos

1. *Project Settings → Database → Connection string*: copiar la de **Session pooler** (puerto 5432).
   Sirve para IPv4 y mantiene la sesión, que la API usa con `set local role dm_app` dentro de transacciones.
   Formato: `postgresql://postgres.REF:CLAVE@aws-0-REGION.pooler.supabase.com:5432/postgres`
2. *Database → SSL Configuration → Download certificate*: guardarlo como `backend/supabase-ca.crt`
   (no se sube al repositorio). Con `DATABASE_SSL_CA` la conexión verifica el certificado;
   en ese caso la URL **no** lleva `sslmode`.
3. Desde el computador, en `backend/`:

   ```bash
   pnpm install
   DATABASE_URL="postgresql://postgres.REF:CLAVE@...:5432/postgres" \
   DATABASE_SSL_CA=./supabase-ca.crt \
   pnpm db:migrate:cumplimiento
   ```

   Aplica `database/cumplimiento/001…005` en orden y las registra en `public.dm_migraciones`
   (volver a correrlo no repite nada). La 005 hace dos cosas propias de Supabase:
   - concede el rol `dm_app` al usuario `postgres` (en Supabase no es superusuario y sin esto
     la API no puede bajar a `dm_app`);
   - quita todo acceso al esquema `dm` a los roles públicos `anon` y `authenticated`.
4. Comprobar en el *SQL Editor*:

   ```sql
   begin; set local role dm_app; select current_user; rollback;   -- debe decir dm_app
   select has_schema_privilege('anon', 'dm', 'usage');            -- debe decir false
   ```

5. **No** agregar `dm` a *API → Exposed schemas*. Los datos solo se leen por la API.

## 3. Archivos (Storage)

1. *Storage → New bucket*: nombre `document-manager`, **Public: desactivado**.
   Límite sugerido de tamaño: 15 MB (el mismo de la API).
2. *Project Settings → API*: copiar `Project URL` y la clave **service_role**.
   La service_role salta las reglas de Supabase: va solo en el servidor, nunca en la app ni en git.
3. La API sube cada archivo con `x-upsert: false`: si la clave ya existe, Supabase rechaza la
   subida y nada se sobrescribe. Cada lectura compara la huella SHA-256 guardada en la base.

## 4. Variables de la API

| Variable | Valor |
|---|---|
| `DATABASE_URL` | Session pooler de Supabase (paso 2.1) |
| `DATABASE_SSL_CA` | Ruta al certificado dentro del contenedor, por ejemplo `/app/supabase-ca.crt` |
| `DATABASE_POOL_MAX` | `10` (bajar si el plan de Supabase tiene pocas conexiones) |
| `APP_SECRET` | 32+ caracteres aleatorios (`openssl rand -base64 48`) |
| `APP_URL` | URL pública de la API |
| `STORAGE_DRIVER` | `supabase` |
| `SUPABASE_URL` | `https://REF.supabase.co` |
| `SUPABASE_SERVICE_ROLE_KEY` | clave service_role |
| `SUPABASE_BUCKET` | `document-manager` |
| `MAIL_TRANSPORT` / `RESEND_API_KEY` / `MAIL_FROM` | correo de activación de trabajadores |
| `ASISTENCIA_MODO` | `apagado` |
| `CORS_ORIGINS` | dominios de la versión web, separados por coma |

Ver `.env.example`. El certificado se monta como archivo secreto del servicio de hosting.

## 5. Desplegar la API

```bash
cd backend
docker build -t document-manager-api .
docker run --env-file .env -p 3000:3000 document-manager-api
```

En Render o Railway: "Deploy from Dockerfile", carpeta `backend`, y las variables del paso 4.
Prueba rápida: `GET https://API/api/health` responde 200 y
`GET https://API/api/cumplimiento/sync/modulos` responde 401 sin sesión.

## 6. Conectar la app

Compilar la app con la URL de la API (no la de Supabase):

```bash
flutter build apk --dart-define=API_URL=https://API/api
```

## Qué guarda Calidad

No hay tablas nuevas: todo va en `dm.registros` (con RLS por empresa, versiones, anulación con
motivo y auditoría) bajo `modulo = 'calidad'`:

| Entidad | Contenido | Reglas que valida el servidor |
|---|---|---|
| `observaciones` | Hoja de levantamiento: ubicación en el plano, responsable, foto original y corregida (`fotoArchivoId`, `evidenciaArchivoId`), aprobación e historial | Levantar exige la foto corregida. Solo el administrador de Calidad aprueba. Una observación aprobada solo la modifica el administrador. |
| `produccion` | Avance y producción: proyecto, torre, piso, unidad, partida, trabajador, monto en CLP (entero), extra, fotos, manifiesto, aprobación e historial | Monto entero en CLP. Entregar exige foto del trabajo. Solo el administrador aprueba o rechaza, y rechazar exige motivo. Lo aprobado no se edita. Un supervisor solo ve y escribe en los proyectos de su alcance. |

Las fotos se suben con `POST /api/cumplimiento/archivos` (campo `archivo`, `modulo=calidad`)
y el registro guarda el id que devuelve.

## Pruebas

`pnpm test` corre todo contra un PostgreSQL local (`test-cumplimiento/`), incluidas
`calidad.test.ts` (reglas de Calidad) y `storage-supabase.test.ts` (adaptador de Storage).
