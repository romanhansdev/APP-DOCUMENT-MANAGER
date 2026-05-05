# Mobile Build Guide

Esta app ya quedo encaminada para compilarse como `iOS` y `Android` con un identificador de app mas real:

- `iOS bundle id`: `com.hansroman.documentmanager`
- `Android applicationId`: `com.hansroman.documentmanager`

Si despues quieres usar otro identificador para App Store o Play Store, conviene cambiar ambos juntos.

## Punto clave

- `APK` sirve para `Android`
- `iPhone` se prueba como `app iOS`
- para personas en terreno con iPhone, la via profesional es `TestFlight`

## 1. Preparacion general

Desde la raiz del proyecto:

```bash
flutter clean
flutter pub get
```

O con atajos del proyecto:

```bash
make prep-mobile
```

## 2. Probar en iPhone

### Simulador iOS

```bash
flutter run -d ios
```

### Build para simulador sin firma

```bash
env LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 flutter build ios --simulator --debug
```

O:

```bash
make ios-sim
```

### iPhone real desde Xcode

1. Abre `ios/Runner.xcworkspace` en Xcode.
2. En `Runner > Signing & Capabilities`, selecciona tu `Team`.
3. Verifica que el `Bundle Identifier` siga siendo unico.
4. Conecta el iPhone y elige el dispositivo.
5. Ejecuta la app desde Xcode.

Si `pod install` falla por codificacion, usa antes:

```bash
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
```

Sin firma Apple, no se puede instalar formalmente la app en los iPhone del equipo.

### TestFlight

1. Configura firma con cuenta Apple Developer.
2. Genera archive desde Xcode.
3. Sube la build a App Store Connect.
4. Invita testers por TestFlight.

## 3. Probar en Android

### Debug rapido

```bash
flutter run -d android
```

### APK debug

```bash
flutter build apk --debug
```

O:

```bash
make android-debug
```

Si Android Studio o Gradle reportan falta de espacio, primero libera disco antes de volver a compilar.

### APK release

```bash
flutter build apk --release
```

O:

```bash
make android-release
```

Ruta esperada:

`build/app/outputs/flutter-apk/app-release.apk`

### App Bundle para Play Store

```bash
flutter build appbundle --release
```

O:

```bash
make android-aab
```

Ruta esperada:

`build/app/outputs/bundle/release/app-release.aab`

## 4. Firma Android release

Antes de publicar en Google Play, hay que crear un keystore y conectarlo al proyecto.

Pasos generales:

1. Crear keystore.
2. Guardar credenciales en `key.properties`.
3. Conectar `signingConfigs` en `android/app/build.gradle.kts`.

## 5. Permisos ya preparados

La app ya tiene base para:

- camara
- galeria
- documentos
- evidencia fotografica

Eso cubre mejor los modulos de `RR.HH`, `Calidad` y `Prevencion`.

## 6. Siguiente paso recomendado

Antes de distribuir a testers en terreno:

1. conectar login real
2. conectar base de datos centralizada
3. revisar icono final
4. revisar splash screen
5. probar exportaciones PDF y archivos en iPhone y Android

## 7. Atajos incluidos

Se agregaron estos comandos en el proyecto:

- `make prep-mobile`
- `make ios-sim`
- `make android-debug`
- `make android-release`
- `make android-aab`

Tambien quedaron scripts equivalentes dentro de `scripts/`.
