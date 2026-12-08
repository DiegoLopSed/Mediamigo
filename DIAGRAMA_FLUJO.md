# Diagrama de flujo — MediAmigo

Vista del flujo del proyecto según la estructura y navegación en `lib/` (v2.3.2).

Documentación: [DOCUMENTACION.md](DOCUMENTACION.md) · OTP: [SMS_CONFIGURACION.md](SMS_CONFIGURACION.md) · Pastillero: [implementation_arduino.md](implementation_arduino.md)

---

## 1. Arranque de la aplicación

```mermaid
flowchart TD
    A([Inicio de la app]) --> B[WidgetsFlutterBinding.ensureInitialized]
    B --> C[Orientación solo vertical]
    C --> D[NotificationService.initialize]
    D --> E[NotificationService.rescheduleAllAlarms]
    E --> F[AlarmLaunchService.handleAppLaunch]
    F --> G[runApp ProviderScope + MediAmigoApp]
    G --> H[HealthDisclaimerGate]
    H -->|Aviso aceptado| I[GoRouter initialLocation /welcome]
    I --> J{redirect: AuthService.isLoggedIn?}
    J -->|Sí| K[Dashboard en MainShellScreen]
    J -->|No| L[WelcomeScreen]
    F -.->|notificación en frío| M[MedicationAlarmRingScreen]
    H -.->|tras aceptar| N[AlarmLaunchService.flushPendingAlarm]
```

| Paso | Archivo | Servicio |
|------|---------|----------|
| Reprogramar alarmas | `main.dart` | `NotificationService` |
| Arranque desde notificación | `main.dart` | `AlarmLaunchService` |
| Aviso médico | `app.dart` | `HealthDisclaimerGate` |
| Sesión | `app_router.dart` | `AuthService` → `SessionService` |

---

## 2. Flujo de navegación (pantallas)

```mermaid
flowchart TD
    subgraph arranque [Arranque]
        MAIN[main.dart]
        GATE[HealthDisclaimerGate]
    end

    subgraph auth [Autenticación — GoRouter]
        WEL[WelcomeScreen /welcome]
        REG[RegistrationScreen /registration]
    end

    subgraph navpush [Navigator.push]
        VER[VerificationScreen OTP]
        ONB[OnboardingPillboxScreen]
        TUT[TutorialScreen]
        ADD[AddMedicationScreen]
        ALM[MedicationAlarmsScreen]
        RING[MedicationAlarmRingScreen]
    end

    subgraph shell [Uso diario — StatefulShellRoute]
        DASH[DashboardScreen /dashboard]
        MED[HomeScreen /medications]
        HIST[MedicationHistoryScreen /history]
        PROF[ProfileHubScreen /profile]
        SET[ProfileSettingsScreen /profile/settings]
        ABOUT[AppInfoScreen /profile/about]
        PBX[PillboxSetupScreen /profile/pillbox]
        PAIR[PillboxPairingWizardScreen /profile/pillbox/pair]
    end

    MAIN --> GATE --> WEL
    GATE -->|sesión activa redirect| DASH

    WEL -->|Login teléfono OK| DASH
    WEL -->|Crear cuenta| REG

    REG -->|Crear cuenta| VER
    REG -->|Atrás| WEL

    VER -->|OTP válido| ONB
    VER -->|Cancelar| REG

    ONB -->|Vincular o más tarde| TUT
    TUT -->|Comenzar u Omitir| DASH

    DASH -->|Menú| MED
    DASH -->|Menú| HIST
    DASH -->|Menú| PROF
    DASH -->|Emergencia| EMG[SMS + llamada]

    MED -->|FAB +| ADD
    MED -->|Toque medicamento| ALM
    ALM -->|Probar alarma| RING

    PROF -->|Configuración| SET
    PROF -->|Acerca de| ABOUT
    PROF -->|Mi pastillero| PBX
    PBX --> PAIR
    SET -->|Cambio de teléfono| VER

    shell -->|Cerrar sesión| WEL
```

---

## 3. Flujo de registro (nueva cuenta)

La verificación OTP ocurre **antes** de persistir. Tras OTP: pastillero → tutorial → dashboard.

```mermaid
flowchart TD
    A[Crear cuenta en WelcomeScreen] --> B{¿Ya hay cuenta?}
    B -->|Sí| C[Diálogo: advertencia de borrado]
    C -->|Cancelar| Z([Fin])
    C -->|Reemplazar| D[AuthService.deleteLocalAccount]
    B -->|No| E[RegistrationScreen]
    D --> E

    E --> F[Paso 1 — Paciente]
    F --> G{Datos válidos?}
    G -->|No| F
    G -->|Sí| H[Paso 2 — Familiar + teléfono]

    H --> I{Formulario válido?}
    I -->|No| H
    I -->|Sí| J[Navigator → VerificationScreen]

    J --> K[VerificationService.sendPhoneCode]
    K --> L[LocalDev o SMS Masivos según AppEnv]
    L --> M[Usuario ingresa código]
    M --> N[VerificationService.verifyPhoneCode]
    N -->|Error| M
    N -->|OK| O[AuthService.register phoneVerified true]

    O --> P[SQLite patients + family_members]
    P --> Q[SessionService.startSession]
    Q --> R[OnboardingPillboxScreen]
    R -->|Vincular / Más tarde| S[TutorialScreen]
    S --> T[context.go /dashboard]
```

| Paso | Campos | Validación |
|------|--------|------------|
| Paciente | Nombre, edad/fecha, condiciones | `Validators`, `InputSanitizer` |
| Familiar | Nombre, parentesco, teléfono +52, contraseña | `FamilyRelations`, `MexicoPhoneField` |
| Verificación | Código OTP | `Validators.verificationCode` |

---

## 4. Flujo de inicio de sesión

```mermaid
flowchart TD
    A[WelcomeScreen] --> B{¿Hay cuenta local?}
    B -->|No| C[Solo panel Crear cuenta]
    B -->|Sí| D[Teléfono + contraseña]
    D --> E[AuthService.login method: phone]
    E --> F[DatabaseService.findFamilyByPhone]
    F --> G{passwordHash coincide?}
    G -->|No| H[Mostrar error]
    G -->|Sí| I[SessionService.startSession]
    I --> J[NotificationService.rescheduleAllAlarms]
    J --> K[go_router → DashboardScreen]
```

---

## 5. Contacto de emergencia

```mermaid
flowchart TD
    A[Botón Avisar a mi familiar] --> B{¿Teléfono 10 dígitos?}
    B -->|No| C[Diálogo: configurar en Perfil]
    B -->|Sí| D[AccessibleDialog confirmación]
    D -->|Cancelar| Z([Fin])
    D -->|Continuar| E[EmergencyContactService.notifyFamily]
    E --> F[IntakeService: historial + resumen]
    F --> G[launchUrl sms:+52...?body=historial]
    G --> H[launchUrl tel:+52...]
    H --> I[AccessibleSnackbar]
```

---

## 6. Medicamentos, alarmas y pastillero

### 6.1 Gestión de medicamentos

```mermaid
flowchart TD
    A[HomeScreen /medications] --> B[Cargar paciente de sesión]
    B --> C[DatabaseService.getMedications]
    C --> D{Lista vacía?}
    D -->|Sí| E[Estado vacío + FAB]
    D -->|No| F[Lista de medicamentos]

    E --> G[AddMedicationScreen]
    F -->|FAB +| G
    F -->|Toque| H[MedicationAlarmsScreen]

    G --> I[Nombre + casilla A-H opcional]
    I --> J{Casilla libre?}
    J -->|No| I
    J -->|Sí| K[insertMedication]
    K --> L[Regresar a HomeScreen]

    H --> M{Acción}
    M -->|Probar alerta| N[previewAlarm + pastillero si vinculado]
    M -->|Agregar alarma| O[insertAlarm + scheduleAlarm]
```

### 6.2 Disparo de alarma

```mermaid
flowchart TD
    A[Sistema Android dispara notificación] --> B{Usuario interactúa}
    B -->|Ya tomé| C[recordTaken + stopAlarm]
    B -->|Detener| D[Cancelar + stop]
    B -->|fullScreenIntent| E[MedicationAlarmRingScreen]
    E -->|Tomé| F[recordTaken]
    E -->|Omitir| G[cancelNotification]
    A -->|Pastillero vinculado| H[PillboxClient posición casilla]
    A -->|App cerrada| I[handleColdStartNotification]
    I --> E
```

### 6.3 Vinculación del pastillero Wi‑Fi

```mermaid
flowchart TD
    A[Onboarding o /profile/pillbox/pair] --> B[Elegir red: hogar / Hotspot / institución]
    B --> C[Slides: qué es / cómo configurar / si falla]
    C --> D[Checklist guiado 70+]
    D --> E[PillboxDiscoveryService]
    E --> F[TCP:7000 + GET /api/status]
    F -->|OK device pastillero| G[PillboxConfigService guardar vínculo]
    F -->|Fallo o zona proveedores| H[Opción avanzada IP o Hotspot]
    G --> I[PillboxSetupScreen pruebas A-H]
```

---

## 7. Arquitectura de capas (`lib/`)

```mermaid
flowchart TB
    subgraph ui [Presentación]
        SCR[screens/]
        PRE[presentation/]
        WGT[widgets/]
    end

    subgraph domain [Modelos]
        PAT[patient / family / medication]
        INT[intake / alarm]
        PBXM[pillbox_compartment]
    end

    subgraph services [Servicios]
        AUTH[auth / session]
        DB[database_service]
        NOTIF[notification / alarm]
        VER[verification_service]
        EMRG[emergency_contact]
        PBXS[device/pillbox_*]
    end

    subgraph routing [Navegación]
        ROUTER[app_router]
        SHELL[MainShellScreen]
    end

    subgraph external [Externos]
        SQLITE[(SQLite)]
        PREFS[(SharedPreferences)]
        SMSAPI[SMS Masivos OTP]
        ANDROID[Alarmas tel/sms]
        PILLBOX[Pastillero LAN :7000]
        ENVFILE[.env dart-define]
    end

    SCR --> AUTH
    PRE --> ROUTER
    AUTH --> DB
    VER --> SMSAPI
    VER --> ENVFILE
    EMRG --> ANDROID
    DB --> SQLITE
    NOTIF --> ANDROID
    PBXS --> PILLBOX
    SHELL --> SCR
```

---

## 8. Mapa de archivos por flujo

| Flujo | Archivos |
|-------|----------|
| Arranque | `main.dart`, `app.dart`, `health_disclaimer_gate.dart` |
| Auth | `welcome_screen.dart`, `registration_screen.dart` |
| OTP | `verification_screen.dart`, `verification_service.dart`, `app_env.dart`, `verification_config.dart` |
| Pastillero onboarding | `onboarding_pillbox_screen.dart`, `pillbox_pairing_wizard_screen.dart` |
| Pastillero runtime | `pillbox_setup_screen.dart`, `services/device/*` |
| Navegación | `main_shell_screen.dart`, `app_drawer.dart`, `app_router.dart` |
| Emergencia | `emergency_contact_service.dart`, `dashboard_screen.dart` |
| Medicamentos / alarmas | `home_screen.dart`, `add_medication_screen.dart`, `medication_alarms_screen.dart` |
| Alarma pantalla | `medication_alarm_ring_screen.dart`, `alarm_launch_service.dart` |
| Perfil / about | `profile_hub_screen.dart`, `app_info_screen.dart` |

---

## 9. Resumen del recorrido del usuario

```mermaid
stateDiagram-v2
    [*] --> AvisoMedico: Abrir app
    AvisoMedico --> Arranque: Aceptar

    Arranque --> Dashboard: Sesión activa
    Arranque --> Bienvenida: Sin sesión

    Bienvenida --> Dashboard: Login OK
    Bienvenida --> Registro: Crear cuenta

    Registro --> VerificacionOTP: Formulario completo
    VerificacionOTP --> OnboardingPastillero: OTP OK
    VerificacionOTP --> Registro: Cancelar
    OnboardingPastillero --> Tutorial: Vincular o después
    Tutorial --> Dashboard: Comenzar / Omitir

    Dashboard --> Medicamentos: Menú
    Dashboard --> Historial: Menú
    Dashboard --> Perfil: Menú
    Dashboard --> Emergencia: SMS + llamada
    Perfil --> MiPastillero: Vincular / probar
    Perfil --> Configuracion: Ajustes
    Configuracion --> VerificacionOTP: Cambio teléfono

    Medicamentos --> Alarmas: Toque
    Alarmas --> AlarmaPantalla: Hora / prueba

    Dashboard --> Bienvenida: Cerrar sesión
```

---

## 10. Verificación OTP (sin correo, sin backend propio)

Credenciales solo por `.env` + `--dart-define-from-file` (`AppEnv`). Sin `SMS_API_KEY` → modo local.

```mermaid
sequenceDiagram
    participant UI as VerificationScreen
    participant VS as VerificationService
    participant CFG as AppEnv/VerificationConfig
    participant API as RcsSmsVerificationApi
    participant SM as SMS Masivos API
    participant LD as LocalDevVerificationApi

    UI->>VS: sendPhoneCode(phone)
    VS->>CFG: useLocalDev / isRcsSmsConfigured
    alt useLocalDev
        VS->>LD: sendCode
        LD-->>VS: sessionId local
    else producción con env
        VS->>API: sendCode
        API->>SM: POST /otp/send
        SM-->>API: sessionId
        API-->>VS: VerificationSession
    end
    VS-->>UI: código enviado

    UI->>VS: verifyPhoneCode(code)
    VS->>API: verifyCode o LocalDev
    alt producción
        API->>SM: POST /otp/verify
        SM-->>API: OK
    end
    VS-->>UI: teléfono verificado
```

---

*Diagramas alineados con `lib/` — MediAmigo 2.3.2 (OTP por env, pastillero LAN, guía de redes, alarmas exactas).*
