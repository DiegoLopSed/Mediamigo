# Permisos de MediAmigo

Documento de los permisos que declara la app (Android) y **por qué** los necesita.  
Fuente técnica: `android/app/src/main/AndroidManifest.xml`.

MediAmigo está pensada para adultos mayores y familiares. Solo pide permisos ligados a recordatorios, emergencia, verificación de teléfono y vínculo Wi‑Fi del pastillero. **No usa Bluetooth** en esta versión.

---

## Resumen rápido

| Permiso | ¿Para qué? | ¿Obligatorio? |
|---------|------------|---------------|
| Internet / red | SMS, llamadas a APIs, pastillero Wi‑Fi | Sí, para esas funciones |
| Wi‑Fi / ubicación (para Wi‑Fi) | Encontrar el pastillero en la red | Sí, para vincular pastillero |
| SMS / teléfono | Verificación y aviso a familiar | Sí, para emergencia y OTP real |
| Notificaciones / alarmas | Recordatorios de tomas | Sí, para alarmas |
| Vibrar / mantener despierto | Que la alarma se note | Recomendado |

---

## Red e Internet

### `INTERNET`
- **Por qué:** Enviar SMS de verificación (cuando no está en modo local), contactar al pastillero por Wi‑Fi (`http://…:7000`) y, si aplica, servicios de mensajería.
- **Sin este permiso:** No hay verificación remota ni control del pastillero.

### `ACCESS_NETWORK_STATE`
- **Por qué:** Saber si hay conexión antes de intentar SMS o búsqueda del pastillero; mensajes de error más claros.
- **Sin este permiso:** La app puede fallar de forma confusa al estar sin red.

### `ACCESS_WIFI_STATE`
- **Por qué:** Leer el estado Wi‑Fi del celular para vincular el pastillero (misma red: casa, Hotspot o red compartida).
- **Sin este permiso:** La búsqueda automática del pastillero es poco fiable.

### `CHANGE_WIFI_MULTICAST_STATE`
- **Por qué:** Facilita descubrimiento en redes locales (tráfico multicast), útil en algunos routers y Hotspots.
- **Sin este permiso:** En ciertas redes la búsqueda puede ser más lenta o incompleta.

### `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION`
- **Por qué:** En Android 10+, el sistema exige ubicación (o permisos equivalentes) para que la app pueda leer datos de la Wi‑Fi (por ejemplo la IP del celular) y encontrar el pastillero.
- **Importante:** MediAmigo **no rastrea su ubicación en un mapa** ni la envía a terceros para publicidad. Se usa para el vínculo Wi‑Fi del pastillero.
- **Sin estos permisos:** En muchos teléfonos no se obtiene la IP Wi‑Fi y falla «Buscar pastillero».

### `NEARBY_WIFI_DEVICES` (Android 13+)
- **Por qué:** Acceso a dispositivos Wi‑Fi cercanos **sin** usar la ubicación para ese fin (`neverForLocation`).
- **Sin este permiso:** En Android reciente puede limitarse el descubrimiento en red.

---

## Teléfono y mensajes

### `SEND_SMS`
- **Por qué:**  
  1. Verificación del teléfono al crear o confirmar la cuenta (OTP), cuando el modo local no está activo.  
  2. Aviso de emergencia al familiar (historial de medicamentos).
- **Sin este permiso:** No se pueden enviar esos SMS desde el dispositivo / flujo de emergencia.

### `CALL_PHONE`
- **Por qué:** Llamar al familiar de contacto en la función de emergencia.
- **Sin este permiso:** Solo podría abrirse el marcador, o fallar la llamada directa.

### `READ_PHONE_STATE`
- **Por qué:** Comprobar estado de la línea / capacidad de llamada o SMS en flujos de emergencia y mensajería.
- **Sin este permiso:** Algunas comprobaciones previas a llamar o enviar SMS pueden fallar.

---

## Alarmas y notificaciones

### `POST_NOTIFICATIONS` (Android 13+)
- **Por qué:** Mostrar recordatorios de tomas de medicamento en la barra de notificaciones.
- **Sin este permiso:** El usuario puede no ver las alarmas.

### `RECEIVE_BOOT_COMPLETED`
- **Por qué:** Tras reiniciar el celular, volver a programar las alarmas de medicamentos.
- **Sin este permiso:** Al apagar y encender el teléfono se pierden recordatorios hasta abrir la app.

### `VIBRATE`
- **Por qué:** Vibrar cuando suena una alarma, además del sonido.
- **Sin este permiso:** Menos perceptibilidad para personas con baja audición.

### `WAKE_LOCK`
- **Por qué:** Permitir que la alarma despierte la pantalla / procese el evento a tiempo.
- **Sin este permiso:** Algunas alarmas pueden retrasarse con el teléfono en reposo.

### `SCHEDULE_EXACT_ALARM` y `USE_EXACT_ALARM`
- **Por qué:** Programar la hora exacta de cada toma (no “cuando el sistema pueda”).
- **Sin estos permisos:** Android puede retrasar alarmas horas enteras o hasta el día siguiente.

### `USE_FULL_SCREEN_INTENT`
- **Por qué:** Mostrar la pantalla de alarma a pantalla completa aunque el teléfono esté bloqueado.
- **Sin este permiso:** El aviso puede quedar solo como notificación pequeña y pasar desapercibido.

### `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`
- **Por qué:** Pedir que MediAmigo no entre en ahorro agresivo de batería (Doze). Con el equipo suspendido, sin esta excepción las alarmas se atrasan o no suenan.
- **Sin este permiso:** En muchos OEM (Samsung, Xiaomi, etc.) las alarmas fallan con la pantalla apagada.

### Qué revisar en Ajustes del teléfono (usuario)
1. **Notificaciones** de MediAmigo → permitidas, canal «Alarmas de medicamentos» en máxima importancia / sonido.
2. **Alarmas exactas** / «Alarmas y recordatorios» → permitidas para MediAmigo.
3. **Batería** → MediAmigo → **Sin restricciones** (no optimizar).
4. **No molestar** → permitir alarmas / excepciones para MediAmigo.
5. Tras guardar una alarma, la app muestra **«Próxima: …»**; debe ser hoy si eligió el día de hoy y la hora aún no pasó.

---

## Consultas a otras apps (`queries`)

No son “permisos” del usuario, pero el sistema las declara para:

| Intención | Motivo |
|-----------|--------|
| `PROCESS_TEXT` | Integración estándar de Flutter con selección de texto |
| `DIAL` (`tel:`) | Abrir marcador / llamadas al familiar |
| `SENDTO` (`sms:`) | Abrir o enviar SMS al familiar |

---

## Pastillero Wi‑Fi (comportamiento)

1. **Al crear la cuenta:** la app ofrece «Vincular pastillero ahora» o **«Intentarlo más tarde»**.
2. **Después:** menú ☰ → **Mi pastillero** (o el ícono Wi‑Fi de la barra superior).
3. Redes soportadas en la guía: **hogar**, **Hotspot del celular**, **red compartida** (escuela, asilo, casa hogar).
4. La app usa HTTP en la red local (`usesCleartextTraffic`); el pastillero no pasa por Internet público en esta versión.

---

## Modo desarrollo (código `123456`)

Si el entorno está en modo local (`USE_LOCAL_DEV=true` o sin `SMS_API_KEY` en `.env`), la verificación **no envía SMS reales** y acepta el código fijo `123456`.  
Los permisos de SMS siguen declarados porque en producción / modo real sí se usan.

---

## Privacidad (compromiso breve)

- Los datos de medicamentos y cuenta se guardan **en el dispositivo** (SQLite / preferencias).
- La ubicación no se usa para seguimiento comercial.
- El pastillero se controla **solo en la Wi‑Fi local** compartida con el celular.

Para dudas técnicas de implementación, ver también `implementation_arduino.md` (protocolo del pastillero) y `SMS_CONFIGURACION.md` (mensajería).
