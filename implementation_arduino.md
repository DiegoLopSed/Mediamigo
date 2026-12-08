# Pastillero Arduino UNO Q ↔ MediAmigo (Wi‑Fi)

## Arquitectura

```
MediAmigo (Flutter)
        │  HTTP GET  http://<IP-UNO-Q>:7000/api/...
        ▼
ARDUINO/python/main.py   (WebUI + Router Bridge)
        │  Bridge.call(...)
        ▼
ARDUINO/sketch/sketch.ino  (servo, LED, OLED, HX711)
```

El UNO Q se conecta al Wi‑Fi desde **App Lab**. La app Python escucha en el puerto **7000**.

## Endpoints actuales (ya funcionales)

| Método | Ruta | Parámetros | Efecto |
|--------|------|------------|--------|
| GET | `/api/status` | — | Descubrimiento (`device: pastillero`) |
| GET | `/api/posicion` | `letra=A..H` | Gira casilla + color LED |
| GET | `/api/imagen` | `nombre=feliz\|pastilla\|bien` | Imagen OLED |
| GET | `/api/apagar` | — | Apaga LEDs |
| GET | `/api/tarar` | — | Tara báscula |
| GET | `/api/calibrar` | `gramos=N` | Calibra factor de escala |

## Vinculación Wi‑Fi (MediAmigo, UI 70+)

Asistente `/profile/pillbox/pair` — sin jerga de Arduino:

1. Elige tipo de red: **hogar**, **Hotspot** o **compartida** (escuela/asilo).
2. Sigue pasos grandes (checklist).
3. La app detecta interfaces locales + puerta de enlace, prioriza candidatos y abre **TCP:7000** antes de `GET /api/status`.
4. Guarda el vínculo y pasa a **Mi pastillero** (pruebas A–H conservadas).

Si una red pública aísla clientes, el asistente recomienda **Hotspot**.

### Redes campus / zona de proveedores (IP `10.x`, p. ej. `10.92.40.12`)

- El descubrimiento prioriza la IP Wi‑Fi del celular y, en modo **red de institución** o IP `10.x`/`172.16–31`, escanea también **subredes /24 vecinas** (±2).
- Timeouts TCP/HTTP más largos en red compartida.
- El asistente muestra **cards + slides** por tipo de red (qué es, cómo configurar, si falla).
- Si la Wi‑Fi es una **zona exclusiva de proveedores** con aislamiento entre clientes: no habrá enlace LAN celular↔pastillero aunque ambos tengan Internet. **Use Hotspot** para las pruebas funcionales (casillas, alarmas, OLED).

Ejemplo:

```
GET http://10.92.40.50:7000/api/posicion?letra=C
GET http://192.168.1.50:7000/api/posicion?letra=C
GET http://192.168.1.50:7000/api/imagen?nombre=pastilla
```

## Casillas A–H

| Letra | Color | Índice |
|-------|-------|--------|
| A | Blanco | 0 |
| B | Morado | 1 |
| C | Azul | 2 |
| D | Rojo | 3 |
| E | Verde | 4 |
| F | Amarillo | 5 |
| G | Naranja | 6 |
| H | Cyan | 7 |

## Flujo MediAmigo

1. Usuario configura la **IP del pastillero** en la app.
2. Al crear/editar un medicamento, asigna una **casilla A–H**.
3. Al sonar la alarma, la app llama:
   - `posicion?letra=X`
   - `imagen?nombre=pastilla`
4. Al confirmar “Ya tomé”:
   - `imagen?nombre=bien`
   - luego `apagar`
5. Si el pastillero no está en red, la app sigue con alarmas locales (modo degradado).

## Carpeta ARDUINO/

| Ruta | Rol |
|------|-----|
| `python/main.py` | Bridge HTTP ↔ sketch |
| `assets/index.html` | Simulador web de prueba |
| `sketch/sketch.ino` | Firmware MCU |
| `app.yaml` | Metadatos App Lab |
| `sketch/sketch.yaml` | Perfil / librerías |

## Implementación Flutter (fase 1)

- `lib/models/pillbox_compartment.dart` — casillas A–H
- `lib/services/device/pillbox_config_service.dart` — IP persistida
- `lib/services/device/pillbox_client.dart` — cliente HTTP
- `lib/services/device/pillbox_sync_service.dart` — alarma ↔ dispositivo
- Columna `compartment_letter` en `medications`
- Pantalla de configuración del pastillero
- Selector de casilla al agregar medicamento
