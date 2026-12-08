# MediAmigo — Notas de versión y funcionamiento

**Versión:** 2.3.2 (build 5)  
**Fecha:** 8 de diciembre de 2026  
**APK:** `MediAmigo-v2.3.2.apk` (generar con `flutter build apk`; no se versiona en Git)

---

## 1. ¿Qué es MediAmigo?

Aplicación Flutter para el **seguimiento de medicamentos** orientada a adultos mayores (70+) y a sus familiares cuidadores.

**Versión en la app:** `2.3.2 (build 5)` — la misma que indica el [README.md](README.md). Se muestra en el menú lateral y en **Acerca de MediAmigo** (`AppInfo.versionDisplay`).

- Recordatorios de medicamentos con alarmas locales
- Registro de tomas (tomada / omitida) e historial
- Cuenta con teléfono (sin correo)
- Aviso al familiar (SMS / llamada) en emergencia
- Vinculación opcional del **pastillero Wi‑Fi** (casillas A–H)

Los datos viven en el teléfono (SQLite). No hay servidor propio de MediAmigo.

---

## 2. Flujo principal de uso

### Crear cuenta
1. Bienvenida → **Crear cuenta**
2. Datos del paciente y del familiar
3. Verificación del teléfono (código)
4. **Pantalla inmediata:** vincular pastillero  
   - o **«Intentarlo más tarde»**
5. Tutorial breve → Inicio

### Código de verificación (esta build)
- Modo local (por defecto / sin `SMS_API_KEY`): use **`123456`** (no envía SMS reales).
- Producción: complete `.env` y ejecute con `--dart-define-from-file=.env` (ver `SMS_CONFIGURACION.md`). No pegue claves en el código fuente.

### Medicamentos y alarmas
1. Menú ☰ → **Medicamentos** → agregar
2. Asignar casilla A–H **opcional** (una casilla = un medicamento)
3. Abrir el medicamento → horarios, registrar toma, probar alarma
4. Al sonar: pantalla grande; si el pastillero está vinculado, gira la casilla

### Pastillero Wi‑Fi
- Tras el registro o menú → **Mi pastillero** / icono Wi‑Fi
- Redes: **hogar**, **Hotspot del celular**, **red compartida** (escuela/universidad/asilo)
- Celular y pastillero en la **misma Wi‑Fi local** (no solo datos móviles sin Hotspot)
- Redes `10.x` / zona de proveedores: la app explica con **cards y slides** cada tipo de Wi‑Fi; si la institución aísla aparatos, use **Hotspot**
- Pruebas de casillas A–H y pantalla del equipo en **Mi pastillero**

### Cómo probar todos los puntos (recomendado)
1. **Hotspot** — prueba completa: búsqueda, casillas A–H, imágenes, alarmas (funciona aunque la red del edificio bloquee).
2. **Hogar** — misma Wi‑Fi del router (sin red de invitados).
3. **Red de institución** — solo si IT permite tráfico entre dispositivos; si es «zona de proveedores» aislada, espere fallo y documente el uso de Hotspot.

### Cerrar sesión
- Menú → **Cerrar sesión**  
- Conserva medicamentos y alarmas; solo cierra la sesión activa

---

## 3. Novedades 2.3.2

### Alarmas (fiabilidad)
- Zona horaria local más robusta (evita que la primera alarma “salte” al día siguiente)
- Modo `alarmClock` + permiso de batería sin restricciones
- Canal de notificación v5; aviso de «Próxima: …» al guardar
- Guía de ajustes en `README_PERMISOS.md`

### Desde 2.3.1
- Cards/slides Wi‑Fi institución-campus, escaneo `10.x`, Hotspot como vía de prueba

---

## 4. Requisitos e instalación del APK

| Ítem | Detalle |
|------|---------|
| Sistema | Android 8.0+ recomendado |
| Archivo | `MediAmigo-v2.3.2.apk` |
| Instalación | Permitir «orígenes desconocidos» / instalar apps desconocidas |
| Red pastillero | Misma Wi‑Fi o Hotspot que el equipo |

**Instalar**
1. Copie el APK al teléfono
2. Ábralo e instale
3. Conceda notificaciones, alarmas exactas y (para pastillero) ubicación/Wi‑Fi si el sistema lo pide

---

## 5. Permisos (resumen)

Ver detalle completo en **[README_PERMISOS.md](README_PERMISOS.md)**.

- Internet / Wi‑Fi / ubicación (para descubrir el pastillero)
- SMS y teléfono (verificación y emergencia; en esta build el OTP es local)
- Notificaciones, alarmas exactas, batería sin restricciones, vibración, arranque (recordatorios)

---

## 6. Limitaciones conocidas

- El pastillero **no** funciona por Internet público: solo red local
- Emulador Android suele **no** alcanzar el pastillero real en la LAN
- Redes de invitados / asilos pueden aislar clientes → usar Hotspot
- Modo OTP local (`123456`) no debe usarse en distribución pública final sin cambiar a SMS real

---

## 7. Archivos relacionados

| Archivo | Contenido |
|---------|-----------|
| `.env.example` | Plantilla de secretos OTP (copiar a `.env`) |
| `README.md` | Visión general e instalación |
| `README_PERMISOS.md` | Permisos y justificación |
| `SMS_CONFIGURACION.md` | OTP vía `.env` (sin tokens en repo) |
| `implementation_arduino.md` | Protocolo Wi‑Fi del pastillero |
| `DOCUMENTACION.md` / `DIAGRAMA_FLUJO.md` | Arquitectura y flujos |

APK: generar con `flutter build apk` o publicar en GitHub Releases (no versionar `.apk`).

---

## 8. Historial breve

| Versión | Cambios principales |
|---------|---------------------|
| **2.3.2** | Alarmas exactas/batería, zona horaria, canal v5, próxima toma al guardar |
| **2.3.1** | Redes campus/proveedores, slides de Wi‑Fi, escaneo 10.x, Hotspot como vía de prueba |
| **2.3.0** | Casillas únicas, alarmas UI, onboarding pastillero, loaders, logout estable |
| **2.2.0** | Descubrimiento Wi‑Fi, asistente de vínculo, código maestro local |
| **2.1.x** | Base medicamentos, alarmas, SMS, perfil |
