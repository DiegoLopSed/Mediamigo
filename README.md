# MediAmigo

**Versión:** 2.3.2 (build 5)  
Aplicación Flutter para el **seguimiento de medicamentos** orientada a adultos mayores (70+) y a sus familiares cuidadores.

MediAmigo ayuda a registrar medicamentos, programar recordatorios locales, anotar tomas (tomada / omitida) y, de forma opcional, vincular un **pastillero Wi‑Fi** (casillas A–H). Los datos viven en el teléfono (SQLite). No hay servidor propio de MediAmigo.

---

## Aviso de conciencia / uso médico

> **MediAmigo no es un dispositivo médico ni sustituye la atención, el diagnóstico, la prescripción o el criterio de un profesional de la salud.**
>
> - Es únicamente un **software de apoyo** para el **seguimiento y registro** de medicamentos según las ingestas y horarios que **el usuario (o su familiar) configure**.
> - **No** recomienda dosis, no ajusta tratamientos y **no** decide si un medicamento debe tomarse o suspenderse.
> - **Jamás automedicarse.** Ante cualquier duda, efecto adverso o problema relacionado con la medicación, **contacte a su médico de confianza** o a los servicios de emergencia.
> - La responsabilidad del tratamiento prescrito y de la correcta administración corresponde al paciente, a sus cuidadores y a su equipo clínico.
>
> Al usar la aplicación usted reconoce este aviso (también se muestra al abrir la app).

---

## ¿Qué hace la app?

| Capacidad | Descripción |
|-----------|-------------|
| Cuenta por teléfono | Registro del familiar + paciente; verificación OTP (local o SMS/RCS) |
| Medicamentos y alarmas | Horarios, notificaciones locales y pantalla de alarma a pantalla completa |
| Historial de tomas | Registro de adherencia (tomada / omitida / pendiente) |
| Emergencia | Aviso al contacto familiar (SMS / llamada según permisos) |
| Pastillero Wi‑Fi (opcional) | Vinculación en red local; giro de casilla A–H al recordatorio |
| Accesibilidad 70+ | Texto amplio, contraste alto, menú lateral y flujos guiados |

---

## Stack tecnológico

| Capa | Tecnología |
|------|------------|
| Framework | Flutter / Dart (^3.11) |
| UI | Material 3, Google Fonts Inter, Riverpod, GoRouter |
| Datos | SQLite (`sqflite`) + `shared_preferences` (sesión / flags) |
| Auth local | Hash SHA-256 de contraseña (sin backend propio) |
| OTP | Modo local (`123456`) o API SMS/RCS; secretos en `.env` (`--dart-define-from-file`) |
| Alarmas | `flutter_local_notifications`, `timezone`, tono insistente en Android |
| Pastillero | HTTP local → Arduino UNO Q (Python bridge puerto **7000** + sketch) |
| Plataforma principal | **Android** (APK). iOS/desktop existen como targets Flutter estándar |

---

## Arquitectura (resumen)

```
┌─────────────────────────────────────────────────────────┐
│  Flutter (MediAmigo)                                    │
│  UI (screens / presentation) → Riverpod → Services      │
│       │                          │                      │
│       │                          ▼                      │
│       │                    SQLite local                 │
│       │                    Notificaciones Android       │
│       └────────── HTTP LAN (opc.) ──────────────────────┤
└───────────────────────────┬─────────────────────────────┘
                            │  GET http://<IP>:7000/api/...
                            ▼
              ARDUINO/python/main.py  →  sketch.ino
              (WebUI + bridge)           (servo, LED, OLED)
```

**Flujo de usuario principal**

1. Aviso médico obligatorio (`HealthDisclaimerGate`)
2. Bienvenida → login o crear cuenta (paciente + familiar)
3. Verificación OTP del teléfono
4. Onboarding del pastillero (o «más tarde»)
5. Tutorial breve → Dashboard
6. Medicamentos / alarmas / historial / Mi pastillero

Estructura de código relevante:

```
lib/
├── main.dart, app.dart
├── core/           # tema, routing, accesibilidad, app_env
├── models/         # dominio (paciente, medicamento, tomas, pastillero)
├── services/       # SQLite, auth, alarmas, OTP, pastillero
├── presentation/   # dashboard, shell, widgets, providers
├── screens/        # welcome, registro, medicamentos, alarmas, device…
└── widgets/        # campos reutilizables
ARDUINO/            # firmware + bridge del pastillero
```

Detalle ampliado: [DOCUMENTACION.md](DOCUMENTACION.md) · flujos: [DIAGRAMA_FLUJO.md](DIAGRAMA_FLUJO.md).

---

## Requisitos previos

### Para desarrollar / compilar

| Requisito | Notas |
|-----------|--------|
| [Flutter](https://docs.flutter.dev/get-started/install) estable | SDK compatible con Dart ^3.11 |
| Android Studio / SDK | `cmdline-tools`, plataforma Android, emulador o dispositivo |
| Git | Clonar el repositorio |
| Java 17 | Usado por el build Android del proyecto |

Compruebe el entorno:

```bash
flutter doctor
flutter --version
```

### Para usar solo el APK en un teléfono

| Requisito | Notas |
|-----------|--------|
| Android 8.0+ (recomendado) | Permitir instalación desde orígenes desconocidos |
| Permisos | Notificaciones, alarmas exactas; Wi‑Fi/ubicación si usa pastillero |
| APK | Generado con `flutter build apk` o publicado en **Releases** del repo (los `.apk` no se versionan en Git) |

Guía de permisos: [README_PERMISOS.md](README_PERMISOS.md).

---

## Instalación completa (desarrollo)

### 1. Clonar el repositorio

```bash
git clone <URL-DEL-REPOSITORIO>
cd mediamigo
```

### 2. Obtener dependencias y entorno

```bash
flutter pub get
cp .env.example .env
```

Edite `.env` solo en su máquina. **No** lo suba a Git (ya está en `.gitignore`).

### 3. Configurar verificación OTP

Por defecto (sin `SMS_API_KEY` o con `USE_LOCAL_DEV=true`) el OTP es **`123456`** y no se envían SMS.

Para SMS/RCS reales: complete las variables en `.env` y consulte [SMS_CONFIGURACION.md](SMS_CONFIGURACION.md). La lectura en código es `lib/core/config/app_env.dart`.

### 4. (Opcional) Google Services

Firebase **no** se usa en el runtime Dart actual. Si más adelante necesita `google-services.json`, cópielo desde la plantilla `android/app/google-services.json.example` en local (el JSON real está ignorado por Git).

### 5. Ejecutar la app

```bash
flutter devices
flutter run --dart-define-from-file=.env
flutter run --dart-define-from-file=.env -d <device_id>
flutter analyze
```

### 6. Generar APK de release

```bash
flutter build apk --release --dart-define-from-file=.env
```

Salida típica:

```text
build/app/outputs/flutter-apk/app-release.apk
```

> Mientras no haya keystore de producción, el `build.gradle.kts` firma release con la config **debug** (válido para pruebas internas, no para Play Store).

Iconos de launcher (si regenera assets):

```bash
dart run flutter_launcher_icons
```

---

## Instalación del pastillero (opcional)

El pastillero **no usa Internet público**: celular y dispositivo deben estar en la **misma red local** (Wi‑Fi hogar, Hotspot del celular o red compartida).

1. Despliegue el contenido de `ARDUINO/` en el **Arduino UNO Q** (App Lab / bridge Python + sketch).
2. Encienda el equipo y conéctelo al Wi‑Fi desde App Lab (puerto HTTP **7000**).
3. En MediAmigo: tras el registro o menú → **Mi pastillero** / asistente de vinculación.
4. Si la red aísla clientes (invitados / asilos), use **Hotspot**.

Protocolo y endpoints: [implementation_arduino.md](implementation_arduino.md).

---

## Instalación en dispositivo (usuario final)

1. Obtenga el APK (Release de GitHub o el generado en el paso de build).
2. Cópielo al teléfono y ábralo.
3. Permita instalar apps de esa fuente.
4. Conceda notificaciones y alarmas exactas cuando el sistema lo pida.
5. Lea y acepte el **aviso médico** al primer arranque.
6. Cree cuenta o inicie sesión; con `.env` en modo local use OTP **`123456`**.

Notas de versión y uso: [NOTAS_VERSION.md](NOTAS_VERSION.md).

---

## Documentación del repositorio

| Documento | Contenido |
|-----------|-----------|
| [NOTAS_VERSION.md](NOTAS_VERSION.md) | Funcionamiento, novedades 2.3.0, limitaciones |
| [README_PERMISOS.md](README_PERMISOS.md) | Permisos Android y justificación |
| [DOCUMENTACION.md](DOCUMENTACION.md) | Arquitectura, servicios, BD, routing |
| [DIAGRAMA_FLUJO.md](DIAGRAMA_FLUJO.md) | Diagramas de flujo y recorridos |
| [SMS_CONFIGURACION.md](SMS_CONFIGURACION.md) | OTP SMS Masivos (RCS + SMS) |
| [implementation_arduino.md](implementation_arduino.md) | Protocolo Wi‑Fi del pastillero |

---

## Licencia y alcance del proyecto

Proyecto académico / de acompañamiento tecnológico. El software se ofrece **tal cual**, sin garantía de idoneidad clínica. El uso de la app **no reemplaza** consulta médica ni supervisión profesional.
