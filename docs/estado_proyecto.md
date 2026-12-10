# Estado del proyecto

Actualizado: 16 de julio de 2026

## Rama de trabajo

- Rama actual: `calidad-supervisores`
- Repositorio app: `/Users/hansroman/Desktop/App-Flutter/document_manager`
- Repositorio web separado: `/Users/hansroman/Desktop/App-Flutter/Documet manager web`

## Como levantar la app

Desde el repo de la app:

```bash
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8097
```

URL usada para revisar la app:

```text
http://127.0.0.1:8097/#/charlas_seguridad
```

Si el puerto esta ocupado, usar el siguiente libre, por ejemplo `8098`.

## Ultimos commits relevantes

- `b768ebb feat: reconoce prestamos en charlas`
- `5fecf3e feat: permite enviar trabajadores a prestamo`
- `ee714f3 feat: modela prestamos de trabajadores`
- `6e74cce fix: estabiliza cruce con rrhh`
- `0584503 feat: prioriza charlas planificadas`
- `e9e6093 feat: agrega evidencias de charla`

## Convencion de commits

Usar Conventional Commits, breve y en espanol:

- `feat`: nueva funcionalidad
- `fix`: correccion
- `docs`: documentacion
- `style`: formato sin logica
- `refactor`: mejora interna sin cambiar funcionalidad
- `test`: pruebas
- `perf`: rendimiento
- `build`: dependencias o build
- `ci`: integracion continua
- `chore`: mantenimiento

Ejemplo:

```text
feat: reconoce prestamos en charlas
```

## Flujo implementado: RRHH + Prevencion

### Charlas planificadas

- El prevencionista deja charlas preparadas desde el programa mensual.
- El supervisor ve sus charlas diarias asignadas por obra.
- Las charlas planificadas llegan con tema, objetivo, acuerdos, riesgos y referencias.
- En la ejecucion, el supervisor solo confirma asistentes, extras, firmas y evidencia.
- El boton de excepcion quedo como `No planificada`.

### Cruce RRHH y charla diaria

- La charla usa RRHH como fuente de asistencia esperada por obra y fecha.
- En pantalla se ve:
  - `RRHH`: trabajadores esperados.
  - `Charla`: asistentes cargados en la charla.
  - `Faltan`: trabajadores esperados que no estan en la charla.
  - `Extras`: personas que no vienen desde RRHH.
- La resolucion de obra quedo robusta: si la sesion no trae obra activa, la charla usa su `obraId`.

### Firmas y evidencias

- Cada asistente puede firmar digitalmente.
- El trabajador firmado cambia de `Firma pendiente` a `Firmado`.
- Se puede volver a firmar.
- La charla puede adjuntar foto del registro fisico firmado o foto grupal.
- Existe vista de evidencias y firmas por charla.

## Flujo implementado: trabajadores a prestamo

### RRHH

- Se agrego estado `A prestamo`.
- En asistencia diaria, un trabajador puede ser enviado a otra obra con:
  - obra destino,
  - jornada completa o medio dia,
  - observacion,
  - responsable que autoriza.
- En la obra base, el dia queda marcado como `A prestamo`.
- En la obra destino, el dia aparece como trabajado para efectos de planilla.
- En la planilla mensual, el dia queda reflejado en la obra donde efectivamente trabajo.

### Prevencion

- En una charla, si se agrega un asistente por RUT, se busca en RRHH.
- Si el RUT corresponde a un trabajador formalmente prestado a esa obra, queda como `Prestamo`.
- Ese trabajador no se trata como visita externa.
- El cruce RRHH/charla no lo cuenta como extra si RRHH ya lo tiene asignado al destino.

## Usuarios de demostración

Se retiraron las claves de demostración escritas en el código y en este documento.
Para una demo con datos ficticios ejecuta `pnpm db:seed:demo` en `backend/`: crea una empresa marcada
como demo y muestra en la terminal claves aleatorias nuevas en cada ejecución.

## Como demostrar el flujo

1. Entrar a RRHH como supervisor.
2. Abrir `Cargar asistencia`.
3. Seleccionar obra base de un trabajador.
4. Usar `Enviar a prestamo`.
5. Seleccionar obra destino, jornada y observacion.
6. Revisar que en obra base quede `A prestamo`.
7. Cambiar a obra destino y verificar que el trabajador aparece como trabajado.
8. Entrar a Prevencion como supervisor de la obra destino.
9. Ejecutar una charla planificada.
10. Agregar el RUT del trabajador prestado.
11. Confirmar que aparece como `Prestamo`, no como `Visita`.
12. Revisar que el cruce RRHH/charla no lo marque como extra indebido.

## Pendientes sugeridos

- Mostrar un panel historico de prestamos por trabajador.
- Permitir cancelar o corregir un prestamo con aprobacion.
- Agregar reporte PDF de charla con firmas, foto y cruce RRHH.
- Mostrar en RRHH un resumen mensual: dias base, dias a prestamo y obra destino.
- Agregar tests unitarios para el calculo de prestamos y cruce RRHH/Prevencion.

## Ultima validacion

Comando ejecutado:

```bash
flutter analyze
```

Resultado: sin errores.
