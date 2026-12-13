# Entrega: Calidad y escáner de cédula (app + backend listo para Supabase)

Base: rama `backend-production` (diseño navy y naranjo). Nada de esto está en GitHub.

## Qué hay de nuevo

**App (Flutter)**
- Calidad → *Hojas de levantamiento*: lista con filtros (Por aprobar, Abiertas, Aprobadas, Todas)
  y hoja por observación con plano, responsable, foto original y corregida, aprobar o rechazar
  (solo administrador) e historial.
- Calidad → *Avance y producción*: panel con filtros, totales en CLP, tabla (tablet) o tarjetas
  (teléfono), detalle con fotos y manifiesto, entregar, aprobar o rechazar con motivo, y "Nuevo registro".
- **Diseño aprobado (maquetas 02b a 06)**: en pantallas anchas, menú lateral con todo Calidad y
  barra superior con ruta, estado de sincronización y usuario. En teléfono, barra simple y botón flotante.
- *Avance y producción* con el diseño nuevo: KPIs, periodo (semana, quincena, mes, todo), pestañas
  por estado, búsqueda, filtros y panel "Por trabajador" / "Cuadrillas".
- *Entrega de partida*: al tocar una fila. Datos, reparto del monto por cuadrilla (en %), línea de
  avance, fotos (entrega y respaldo del extra), manifiesto, comprobante PDF, observaciones e historial.
- *Entregas y manifiestos*: lo que falta aprobar, lo que no tiene manifiesto y lo entregado.
- *Cuadrillas*: crear equipos con trabajadores de RR.HH., ver lo que hizo cada integrante y su total.
- *Informes y reportes*: **PDF de pago por cuadrilla o por trabajador** para un rango de fechas
  (quincena por defecto). Agrupa por edificio/torre y piso, con depto, partida y monto, subtotales,
  total por persona, firmas y anexo con fotos de los extras (y manifiestos si se marca). También
  informe de extras, resumen de obra y Excel (detalle, por trabajador, por cuadrilla).
- Las fotos se guardan en el equipo y se suben al servidor cuando hay sesión.
- Se sincronizan como `calidad/observaciones`, `calidad/produccion` y `calidad/cuadrillas`.

**Backend (NestJS + PostgreSQL)**
- Nueva entidad `calidad/produccion` y campos nuevos en `calidad/observaciones`.
- Reglas en el servidor: levantar y entregar exigen foto; solo el administrador de Calidad aprueba
  o rechaza; rechazar exige motivo; lo aprobado no se edita; montos enteros en CLP.
- Migración `005_supabase_y_calidad.sql`, archivos en Supabase Storage (bucket privado, sin
  sobrescritura), conexión TLS verificada y `Dockerfile`.
- Nueva entidad `calidad/cuadrillas` (por proyecto, al menos un integrante) y campos `cuadrillaId` y
  `reparto` en producción. El servidor exige que el reparto sume 100% y sin trabajadores repetidos.
- Guía paso a paso: `backend/SUPABASE.md`.

## Cómo probar

```bash
# App, con datos de ejemplo y sin servidor
flutter pub get
flutter run            # Inicio → Calidad → Avance y producción, Cuadrillas, Informes y reportes
flutter test           # 40 pruebas

# Backend (necesita PostgreSQL local)
cd backend && pnpm install && pnpm test   # 65 pruebas
```

## Notas
- Este zip no trae la carpeta `diseno/` del repositorio: eran propuestas antiguas en HTML (índigo, cobalto, etc.) que no usa la app. Para ver la app real hay que correrla con `flutter run`.
- En la edición piloto (`--dart-define=EDICION=mvp`) Calidad sigue oculta ("Próximamente").
- En la versión web las fotos no quedan guardadas al cerrar el navegador si no hay sesión con el servidor.
- Firma con huella: sin cambios, queda pendiente de tu decisión.

## Escáner de cédula (RR.HH.)

**App**
- RR.HH. → *Ingresar trabajador* → tarjeta **Escanear cédula** (teléfono y tablet, Android e iPad).
- Paso 1, reverso: la cámara lee sola las 3 líneas de abajo de la cédula (zona de lectura OACI) y
  verifica sus dígitos de control y el dígito verificador del RUT. Si no lee, el botón naranjo toma
  una foto y la lee igual.
- Paso 2, frente: foto que se guarda como documento "Cédula de identidad" del trabajador y que
  además devuelve las tildes de los nombres (el reverso no las trae).
- Paso 3, revisión: todo se puede corregir. Avisa si el RUT es inválido, si la cédula está vencida,
  si es menor de edad o si el trabajador ya existe (en ese caso abre su ficha).
- La ficha queda prellenada (nombres, apellidos, RUT, nacionalidad, fecha de nacimiento y sexo,
  marcados "Tomado de la cédula"). Fecha de nacimiento y sexo son campos nuevos de la ficha.
- En tablet horizontal la cámara y los datos se ven lado a lado.
- La imagen no sale del equipo: el lector de texto es el del teléfono (ML Kit).
- En computador y web no hay escáner: la ficha se llena a mano como antes.
- Reemplaza la pantalla antigua `lib/pages/scan_cedula_page.dart`, que no estaba conectada a RR.HH.
- Dependencia nueva: `camera` (lectura en vivo). Permisos de cámara ya estaban en Android e iOS.

**Backend**
- `POST /api/cumplimiento/rrhh/cedula` con `{ "texto": "<lo leído del reverso>" }`: devuelve los
  datos verificados y la ficha existente si el RUT ya está en RR.HH. (422 si no hay zona de lectura).
- Ficha `rrhh/trabajadores` con campos nuevos: `nacionalidad`, `fecha_nacimiento`, `sexo`,
  `cedula_numero`, `cedula_vencimiento`, `cedula_frente_archivo_id`, `cedula_reverso_archivo_id`,
  `origen_datos`. Rechaza fechas de nacimiento de menores de 15 años.
- `rrhh/documentos_trabajador` acepta `archivoId` (foto subida a Supabase Storage).
- No requiere migración: los registros se guardan en `dm.registros`.

## Probar en un teléfono

```bash
flutter run -d <id-del-teléfono>   # RR.HH. → Ingresar trabajador → Escanear
```
