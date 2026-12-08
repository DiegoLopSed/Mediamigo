# MediAmigo — Documentación del proyecto

Aplicación Flutter para el **seguimiento de medicamentos** de pacientes, orientada a adultos mayores y sus familiares. Incluye registro local, alarmas de recordatorio, verificación OTP por SMS/RCS (credenciales vía `.env`), pastillero Wi‑Fi opcional y contacto de emergencia vía el teléfono registrado.

> **Aviso:** MediAmigo no sustituye atención médica. Ver el disclaimer en [README.md](README.md).

---

## 1. Descripción general

| Aspecto | Detalle |
|---------|---------|
| **Nombre** | MediAmigo (`mediamigo`) |
| **Versión** | 2.3.2+5 |
| **SDK Dart** | ^3.11.4 |
| **Plataforma principal** | Android (alarmas locales, tono de despertador) |
| **Base de datos** | SQLite (`sqflite`) — tablas `patients` / `family_members` |
| **Autenticación** | Local (hash SHA-256 de contraseña) |
| **Verificación OTP** | Local (`123456`) o SMS Masivos; secretos en `.env` vía `--dart-define-from-file` |
| **Pastillero** | Opcional — HTTP LAN puerto 7000 (Arduino UNO Q) |
| **Backend propio** | Ninguno — datos locales + API externa solo para OTP |
| **Navegación** | `go_router` + menú lateral (`AppDrawer`) en `MainShellScreen` |
| **Estado UI** | `flutter_riverpod` (dashboard, tema, pastillero) |

### Estructura de carpetas (`lib/`)

```
lib/
├── main.dart                          # Entrada: alarmas, arranque en frío
├── app.dart                           # MaterialApp.router + HealthDisclaimerGate
├── core/
│   ├── config/
│   │   └── app_env.dart               # fromEnvironment (.env / dart-define)
│   ├── constants/
│   │   ├── accessibility.dart         # Reglas WCAG / 60+
│   │   ├── app_info.dart              # Metadatos y features públicas
│   │   └── spacing.dart               # AppSpacing
│   ├── routing/
│   │   ├── app_router.dart            # GoRouter, redirect, shell
│   │   ├── app_routes.dart
│   │   └── slide_page_route.dart
│   └── theme/                         # colors, typography, app_theme
├── constants/                         # family_relations, profile_types
├── models/                            # paciente, medicamento, tomas, pastillero…
├── screens/
│   ├── welcome/, registration/, verification/, tutorial/
│   ├── onboarding/                    # OnboardingPillboxScreen
│   ├── home/, medications/, alarms/
│   ├── device/                        # Mi pastillero + asistente de vínculo
│   ├── profile/, about/
├── presentation/
│   ├── screens/dashboard/, shell/
│   ├── providers/                     # dashboard, tema, pillbox_status
│   ├── navigation/                    # pillbox_navigation
│   └── widgets/                       # buttons, cards, device, feedback, layout
├── services/
│   ├── database_service.dart, auth_service.dart, session_service.dart
│   ├── notification_service.dart, alarm_*, intake_service.dart
│   ├── verification_service.dart + verification/
│   ├── emergency_contact_service.dart, profile_service.dart
│   └── device/                        # pillbox_client, discovery, sync, config
├── theme/, utils/, widgets/
```

> `database_schema_v2.dart` define tablas futuras (`accounts` / `user_profiles` / `care_links`). El runtime actual usa `patients` + `family_members`.

### Flujo principal

1. **HealthDisclaimerGate** → aviso médico obligatorio.
2. **Bienvenida** → login por teléfono o registro del familiar.
3. **Verificación OTP** → código antes de persistir la cuenta.
4. **Onboarding pastillero** → vincular ahora o «más tarde».
5. **Tutorial** → introducción breve (opcional).
6. **Dashboard** → resumen diario, emergencia, menú lateral.
7. **Medicamentos / alarmas / pastillero** → uso diario.

---

## 2. Autenticación y verificación

### Login

- Solo **teléfono + contraseña** en la UI (`LoginMethod.phone`).
- Sin verificación por correo electrónico.

### Registro

- Dos pasos: datos del paciente → cuenta del familiar.
- `VerificationScreen` **antes** de `AuthService.register`.
- Tras OTP válido: SQLite + `phoneVerified = true` → `OnboardingPillboxScreen` → tutorial → dashboard.
- Correo interno derivado (`tel+{phone}@mediamigo.local`); no se usa en la UI.

### Verificación OTP

| Archivo | Rol |
|---------|-----|
| `core/config/app_env.dart` | Lectura compile-time desde `.env` |
| `services/verification/verification_config.dart` | Fachada tipada (sin secretos en fuente) |
| `services/verification/rcs_sms_verification_api.dart` | Integración SMS Masivos / RCS |
| `services/verification/local_dev_verification_api.dart` | OTP fijo en desarrollo |
| `verification_service.dart` | Orquestación send/verify/resend |

Configuración: [SMS_CONFIGURACION.md](SMS_CONFIGURACION.md) (solo `.env`, sin tokens en docs).

### Re-verificación en perfil

Cambio de teléfono en **Mi cuenta → Configuración** → `phoneVerified = false` → botón para `VerificationScreen`.

---

## 3. Navegación y routing

### Rutas GoRouter (`app_routes.dart`)

| Ruta | Pantalla | Descripción |
|------|----------|-------------|
| `/welcome` | `WelcomeScreen` | Login / registro |
| `/registration` | `RegistrationScreen` | Registro 2 pasos |
| `/dashboard` | `DashboardScreen` | Inicio (shell) |
| `/medications` | `HomeScreen` | Lista de medicamentos |
| `/history` | `MedicationHistoryScreen` | Historial |
| `/profile` | `ProfileHubScreen` | Cuenta |
| `/profile/settings` | `ProfileSettingsScreen` | Edición |
| `/profile/about` | `AppInfoScreen` | Acerca de |
| `/profile/pillbox` | `PillboxSetupScreen` | Mi pastillero |
| `/profile/pillbox/pair` | `PillboxPairingWizardScreen` | Asistente Wi‑Fi |

### Redirect de sesión

- Sin sesión fuera de `/welcome` o `/registration` → `/welcome`.
- Con sesión en auth → `/dashboard`.
- `AlarmLaunchService.navigatorKey` como `navigatorKey` global.

### Pantallas fuera del router (`Navigator.push`)

| Pantalla | Origen |
|----------|--------|
| `VerificationScreen` | Registro / configuración |
| `OnboardingPillboxScreen` | Tras registro |
| `TutorialScreen` | Tras onboarding pastillero |
| `AddMedicationScreen` | `HomeScreen` |
| `MedicationAlarmsScreen` | Toque de medicamento |
| `MedicationAlarmRingScreen` | Notificación / arranque en frío |

### Shell y drawer

`MainShellScreen` + `StatefulShellRoute.indexedStack` + drawer: Inicio, Medicamentos, Historial, Mi cuenta.

---

## 4. Pastillero Wi‑Fi

| Componente | Rol |
|------------|-----|
| `PillboxDiscoveryService` | Escaneo LAN / Hotspot; en `10.x` amplía subredes vecinas |
| `PillboxClient` | HTTP `http://<IP>:7000/api/...` |
| `PillboxConfigService` | Persistencia del vínculo |
| `PillboxSyncService` | Reconexión y sync |
| `compartment_picker` | Casillas A–H (una por medicamento) |
| `PillboxNetworkKind` | Hogar / Hotspot / institución + slides de guía |

- Celular y pastillero en la **misma red local**.
- Asistente: cards + slides (qué es la red, cómo configurarla, qué hacer si falla). En zona de proveedores aislada → Hotspot.
- Protocolo: [implementation_arduino.md](implementation_arduino.md).
- Firmware: carpeta `ARDUINO/`.

---

## 5. Contacto de emergencia

El teléfono de la cuenta familiar es el contacto de emergencia.

1. Validación 10 dígitos.
2. Confirmación (`AccessibleDialog`).
3. SMS con historial reciente vía `url_launcher` (`sms:`) + marcador (`tel:`).

> La app **no envía SMS en segundo plano**; el usuario confirma el envío. No requiere `SEND_SMS`.

---

## 6. Base de datos SQLite

| Constante | Valor |
|-----------|-------|
| `_dbName` | `mediamigo.db` |
| `_dbVersion` | `2` |

### Tablas activas

| Tabla | Descripción |
|-------|-------------|
| `patients` | Paciente |
| `family_members` | Cuenta familiar (login, teléfono, hash) |
| `medications` | Medicamentos (+ casilla pastillero opcional) |
| `medication_alarms` | Horarios semanales |
| `medication_intakes` | Adherencia |

`SessionService` guarda `patientId` en `SharedPreferences`.

---

## 7. Alarmas y notificaciones

| Servicio | Responsabilidad |
|----------|-----------------|
| `NotificationService` | Canal `medication_alarm_v5`, `alarmClock`, zona horaria robusta |
| `AlarmSoundService` | Tono insistente |
| `AlarmLaunchService` | Pantalla completa / cold start |
| `notification_response_handler.dart` | «Ya tomé» / «Detener» |

Permisos clave: notificaciones, alarmas exactas, pantalla completa y **sin restricciones de batería** (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`). Al guardar se muestra «Próxima: …».

Si hay pastillero vinculado y casilla asignada, el disparo puede girar la casilla vía HTTP local.

---

## 8. Tema y accesibilidad

Paleta teal/crema (`AppColors`): primario `#0D9488`, fondo `#FEF7ED`, alerta `#DC2626`.

- `textScaler: 1.0` y `boldText: true`.
- `themeModeProvider` claro/oscuro.

---

## 9. Servicios principales

| Servicio | Responsabilidad |
|----------|-----------------|
| `DatabaseService` | SQLite CRUD |
| `AuthService` / `SessionService` | Cuenta y sesión |
| `NotificationService` | Alarmas Android |
| `VerificationService` | OTP |
| `IntakeService` | Historial |
| `EmergencyContactService` | SMS + llamada |
| `ProfileService` | Perfil |
| `Pillbox*` | Dispositivo Wi‑Fi |

---

## 10. Dependencias principales

| Paquete | Uso |
|---------|-----|
| `sqflite` | BD local |
| `flutter_local_notifications` | Alarmas |
| `flutter_ringtone_player` | Tono |
| `flutter_timezone` + `timezone` | Zona horaria |
| `go_router` / `flutter_riverpod` | Navegación / estado |
| `http` | OTP + pastillero |
| `network_info_plus` | Interfaces Wi‑Fi |
| `permission_handler` | Permisos runtime |
| `url_launcher` | `tel:` / `sms:` |
| `shared_preferences` / `crypto` | Sesión / hash |
| `google_fonts` / `material_symbols_icons` | UI |

> **Firebase no se usa en el runtime Dart actual.** `google-services.json` está fuera del repo (plantilla `.example`).

---

## 11. Desarrollo y pruebas

```bash
cp .env.example .env
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=.env
```

Sin `SMS_API_KEY` o con `USE_LOCAL_DEV=true`, el OTP es **`123456`**.

### Tests

`test/verification_service_test.dart` — envío/verificación en modo local.

### Documentación relacionada

- [DIAGRAMA_FLUJO.md](DIAGRAMA_FLUJO.md)
- [SMS_CONFIGURACION.md](SMS_CONFIGURACION.md)
- [README_PERMISOS.md](README_PERMISOS.md)
- [implementation_arduino.md](implementation_arduino.md)
- [NOTAS_VERSION.md](NOTAS_VERSION.md)

---

## 12. Convención de comentarios

| Símbolo | Uso |
|---------|-----|
| `//*` | Propósito / flujo |
| `//?` | Dependencias |
| `//!` | Crítico (seguridad, emergencia) |

---

*Documentación alineada con MediAmigo 2.3.2 — datos locales, OTP por env, pastillero LAN, sin backend propio.*
