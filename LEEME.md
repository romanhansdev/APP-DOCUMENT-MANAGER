# Document Manager: entrega completa (8 dic 2026, 17:30)

Nada de esto se subió a GitHub. No hay push ni PR.

## Contenido

- `app/`: la app Flutter y el backend NestJS (`app/backend`), con los cambios hasta hoy.
  Se excluyeron `node_modules`, `build`, `dist`, `.dart_tool` y los archivos `.env`.
- `diseno/`: todas las propuestas de diseño (v1 a v10). El logo oficial está en
  `diseno/logo-oficial-v10/` (SVG en vector, íconos PNG y capturas de la app).
  `diseno/tablero-actual/` tiene los mockups navy/naranja del tablero.
- `document-manager-web.zip`: el prototipo web (React).
- `app-flutter-web-compilada.zip`: la app Flutter ya compilada para web. Para verla:
  descomprime y corre `python3 -m http.server` dentro de `web/`.

## Backend (app/backend)

1. Copia `.env.example` a `.env`. Completa `DATABASE_URL` y `APP_SECRET` (mínimo 32 caracteres).
2. `pnpm install`
3. `pnpm db:migrate:cumplimiento` crea el esquema `dm` en PostgreSQL 16.
4. `pnpm db:seed:demo` crea una empresa ficticia y muestra claves nuevas al azar.
5. `pnpm start:dev`
6. `pnpm test` corre 56 tests de integración. Necesita un Postgres local.

Qué guarda en la base:
- EPP, charlas y documentos firmados por el trabajador con su clave, con huella SHA-256.
- Todos los módulos: prevención, calidad, RR.HH. (con préstamos y finiquitos) y avance.
  Hay roles por módulo, versiones, historial y archivos.
- Nada se borra: los registros se anulan con motivo.
- La asistencia y los sueldos siguen apagados en la API y en la base hasta certificar.
- Portal del fiscalizador en `/api/cumplimiento/portal`.
- Página para que el trabajador cree su clave en `/api/cumplimiento/activar`.

## App (app/)

- `flutter run --dart-define=API_URL=http://TU-IP:3000/api` (en un teléfono real no sirve localhost).
- Los usuarios demo con PIN solo funcionan con `--dart-define=DEMO_PIN=1234`.
- Para trabajar con el servidor, usa "Ingresar con la cuenta de la empresa" en Prevención.
  Los cambios se guardan primero en el teléfono y se sincronizan con el servidor.

## Diseño nuevo en la app (navy #1F2E4D + naranja #F07A1A)

- Logo oficial redibujado en vector desde tu imagen: `lib/core/marca/marca.dart`
  (`SimboloMarca`, `IconoMarca`, `NombreMarca`, `LogoMarca`). No usa imágenes, se ve nítido en cualquier tamaño.
- Login nuevo: fondo navy con siluetas de obra, logo en cuadro blanco, "DOCUMENT MANAGER / SITE & COMPLIANCE",
  tarjeta con correo y clave, botón navy y acceso "Soy trabajador: firmar mis documentos".
  La cuenta demo solo aparece si compilas con `DEMO_PIN`.
- Tema global navy/naranja (botones, campos, calendario, avisos). Se reemplazó la paleta azul y la beige.
- Inicio: logo en la barra y módulos con color propio (Prevención naranja, RR.HH. navy, Calidad verde).
- Dentro de cada módulo, el mismo diseño del mockup: título grande con "‹ Atrás", tarjeta navy
  con el dato principal, accesos en tarjetas blancas y campos como los del login.
  Aplica a la entrada y al menú de Prevención (administrador, prevencionista y supervisor),
  al panel de obra, a la entrada y al menú de RR.HH. y a la entrada y al panel de Calidad.
  Las piezas comunes están en `lib/core/marca/ui_marca.dart`.
- RR.HH. ahora tiene acceso directo a "Entrega de EPP". Asistencia y sueldos aparecen como
  aviso de "apagados hasta certificar".
- Las cuentas demo de cada módulo solo aparecen si compilas con `DEMO_PIN`.
- Íconos de la app actualizados en Android, iOS y web (favicon y manifest).

## App de escritorio (Windows y Mac)

El proyecto ahora trae las carpetas `windows/` y `macos/`. La app de escritorio se compila
en un computador con ese sistema; no se puede compilar desde otro.

**Windows** (necesita Visual Studio 2022 con "Desarrollo para el escritorio con C++"):
```
flutter config --enable-windows-desktop
flutter run -d windows --dart-define=API_URL=http://localhost:3000/api
flutter build windows --release --dart-define=API_URL=https://TU-SERVIDOR/api
```
El programa queda en `build\windows\x64\runner\Release\` (copia la carpeta completa).

**Mac** (necesita Xcode y CocoaPods):
```
flutter config --enable-macos-desktop
flutter run -d macos --dart-define=API_URL=http://localhost:3000/api
flutter build macos --release --dart-define=API_URL=https://TU-SERVIDOR/api
```
La app queda en `build/macos/Build/Products/Release/Document Manager.app`.

Diferencias con el teléfono:
- No hay cámara: donde la app pide "tomar foto", en el computador se elige un archivo de imagen.
- El escaneo de cédula solo funciona en el teléfono; en el computador los datos se ingresan a mano.
- En Mac la app pide permiso para micrófono y dictado la primera vez que se dicta una observación.

Para probar en el navegador del computador: agrega `http://localhost:8080` a `CORS_ORIGINS`
en `backend/.env` y corre `flutter run -d chrome --web-port 8080 --dart-define=API_URL=http://localhost:3000/api`.
