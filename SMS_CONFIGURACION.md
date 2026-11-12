# Configuración OTP (SMS / RCS)

MediAmigo puede validar el teléfono con **SMS Masivos** (RCS con fallback a SMS) o en **modo local** sin red.

Las credenciales **no** van en el código fuente. Se inyectan en compile-time desde un archivo `.env` (ignorado por Git).

Documentación: [DOCUMENTACION.md](DOCUMENTACION.md) · Diagramas: [DIAGRAMA_FLUJO.md](DIAGRAMA_FLUJO.md)

---

## 1. Archivo de entorno

```bash
cp .env.example .env
```

Variables relevantes (ver `.env.example`):

| Variable | Descripción |
|----------|-------------|
| `USE_LOCAL_DEV` | `true` = sin SMS reales |
| `DEV_VERIFICATION_CODE` | Código aceptado en modo local (por defecto `123456`) |
| `SMS_API_KEY` | API Key del panel del proveedor (secreto) |
| `SMS_COMPANY_NAME` | Nombre de empresa en el proveedor |
| `SMS_OTP_TEMPLATE` | Plantilla OTP |
| `PREFER_RCS_CHANNEL` | Preferir RCS si hay remitente |
| `RCS_SENDER` | Remitente RCS (vacío = solo SMS) |
| `SMS_SENDER` | Remitente SMS opcional |

> Si `SMS_API_KEY` está vacío, la app fuerza modo local aunque `USE_LOCAL_DEV=false`.

---

## 2. Modo desarrollo (recomendado al clonar)

En `.env`:

```env
USE_LOCAL_DEV=true
DEV_VERIFICATION_CODE=123456
SMS_API_KEY=
```

Ejecutar:

```bash
flutter run --dart-define-from-file=.env
```

El usuario ingresa `123456` en la pantalla de verificación. No se envían mensajes reales.

---

## 3. Producción (SMS / RCS)

1. Cree cuenta en el proveedor de mensajería y obtenga su API Key en el panel (Integraciones).
2. Complete `.env` local (nunca lo suba a Git):

```env
USE_LOCAL_DEV=false
SMS_API_KEY=su_clave_aqui
SMS_COMPANY_NAME=MediAmigo
SMS_OTP_TEMPLATE=l
PREFER_RCS_CHANNEL=true
RCS_SENDER=su_remitente_rcs
SMS_SENDER=
```

3. Compile o ejecute con el archivo de defines:

```bash
flutter run --dart-define-from-file=.env
flutter build apk --release --dart-define-from-file=.env
```

### Solo SMS (sin RCS)

Deje `RCS_SENDER` vacío. La app usará SMS automáticamente.

---

## 4. Endpoints del proveedor

| Acción | Endpoint |
|--------|----------|
| Enviar | `POST https://api.smsmasivos.com.mx/otp/send` |
| Verificar | `POST https://api.smsmasivos.com.mx/otp/verify` |
| Reenviar | `POST https://api.smsmasivos.com.mx/otp/resend` |

La validación del código es **server-side** en el proveedor.

---

## 5. Seguridad

- `.env` está en `.gitignore`. Solo se versiona `.env.example` (sin secretos).
- Lectura en código: `lib/core/config/app_env.dart` → `VerificationConfig`.
- Rote la API Key si alguna vez se filtró en el working tree o en un APK compartido.
- En un cliente móvil la clave sigue siendo extraíble del binario; para máxima seguridad haría falta un backend propio (fuera del alcance actual).

Docs del proveedor: [app.smsmasivos.com.mx/api-docs/v2](https://app.smsmasivos.com.mx/api-docs/v2)
