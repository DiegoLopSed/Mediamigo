"""
Pastillero electrónico - lado Linux (Python)

Por ahora una página web (assets/index.html) simula las órdenes que más adelante
enviará la app Flutter del celular por Wi-Fi. Cada orden se pasa al sketch
(microcontrolador) por el Router Bridge.
"""

from arduino.app_utils import App, Bridge
from arduino.app_bricks.web_ui import WebUI

LETRAS = "ABCDEFGH"
COLORES = {
    "A": "blanco",
    "B": "morado",
    "C": "azul",
    "D": "rojo",
    "E": "verde",
    "F": "amarillo",
    "G": "naranja",
    "H": "cyan",
}
IMAGENES = {"feliz": 1, "pastilla": 2, "bien": 3}

ui = WebUI()


def activar_toma(letra: str):
    """Gira el pastillero a la casilla de la letra y prende la tira de su color."""
    letra = letra.strip().upper()
    if len(letra) != 1 or letra not in LETRAS:
        return {"ok": False, "error": "La letra debe ser de la A a la H"}
    Bridge.call("posicion", LETRAS.index(letra))
    print(f"Casilla {letra} -> {COLORES[letra]}")
    return {"ok": True, "letra": letra, "color": COLORES[letra]}


def mostrar_imagen(nombre: str):
    if nombre not in IMAGENES:
        return {"ok": False, "error": f"Imagen desconocida: {nombre}"}
    Bridge.call("imagen", IMAGENES[nombre])
    return {"ok": True, "imagen": nombre}


def apagar_leds():
    Bridge.call("apagar")
    return {"ok": True}


def tarar():
    Bridge.call("tarar")
    return {"ok": True}


def calibrar(gramos: int):
    if gramos <= 0:
        return {"ok": False, "error": "Indica un peso conocido en gramos"}
    Bridge.call("calibrar", gramos)
    return {"ok": True, "gramos": gramos}


def diag_servo(angulo: int, ancho_us: int, periodo_max_us: int):
    """Diagnóstico temporal del servo enviado por el sketch."""
    print(f"[servo] angulo={angulo} pulso={ancho_us}us periodo_max={periodo_max_us}us")


def estado():
    """Respuesta rápida para que MediAmigo descubra el pastillero en la red."""
    return {
        "ok": True,
        "device": "pastillero",
        "name": "MediAmigo",
        "compartments": list(LETRAS),
    }


Bridge.provide("diag_servo", diag_servo)

ui.expose_api("GET", "/api/status", estado)
ui.expose_api("GET", "/api/posicion", activar_toma)
ui.expose_api("GET", "/api/imagen", mostrar_imagen)
ui.expose_api("GET", "/api/apagar", apagar_leds)
ui.expose_api("GET", "/api/tarar", tarar)
ui.expose_api("GET", "/api/calibrar", calibrar)


# ----------------------------------------------------------------------------
# CONEXIÓN CON LA APP DEL CELULAR (Flutter) VÍA WI-FI  -- aún no se usa --
# ----------------------------------------------------------------------------
# El UNO Q se conecta al Wi-Fi desde App Lab (Configuración de la placa > Wi-Fi).
# Una vez conectado, esta misma app ya escucha en la red en:
#     http://<ip-del-uno-q>:7000
# así que el celular puede usar los mismos endpoints que la página web, p. ej.:
#     GET http://<ip-del-uno-q>:7000/api/posicion?letra=C
#     GET http://<ip-del-uno-q>:7000/api/imagen?nombre=pastilla
#
# Para que la app Flutter mande los horarios y el pastillero los ejecute solo:
#
# import json
# import time
# from datetime import datetime
# from pydantic import BaseModel
#
# ARCHIVO_HORARIOS = "/app/data/horarios.json"
# horarios = []          # [{"hora": "08:30", "letra": "A", "pastilla": "Losartán"}, ...]
# ultima_toma = None
#
# class Toma(BaseModel):
#     hora: str           # "HH:MM"
#     letra: str          # "A".."H" -> casilla y color del wearable
#     pastilla: str
#
# def recibir_horarios(tomas: list[Toma]):
#     """El celular envía (POST JSON) la lista completa de tomas."""
#     global horarios
#     horarios = [t.model_dump() for t in tomas]
#     with open(ARCHIVO_HORARIOS, "w") as f:
#         json.dump(horarios, f)
#     return {"ok": True, "tomas": len(horarios)}
#
# def obtener_horarios():
#     return horarios
#
# ui.expose_api("POST", "/api/horarios", recibir_horarios)
# ui.expose_api("GET", "/api/horarios", obtener_horarios)
#
# def revisar_horarios():
#     """Se llama cada pocos segundos: si es hora de una toma, la activa."""
#     global ultima_toma
#     ahora = datetime.now().strftime("%H:%M")
#     for toma in horarios:
#         clave = (ahora, toma["letra"])
#         if toma["hora"] == ahora and ultima_toma != clave:
#             ultima_toma = clave
#             activar_toma(toma["letra"])
#             Bridge.call("imagen", IMAGENES["pastilla"])
#
# def loop():
#     revisar_horarios()
#     time.sleep(5)
#
# # Para avisar al celular cuántas pastillas se tomaron (si el sketch las envía
# # con Bridge.notify("pastillas_tomadas", n)):
# def pastillas_tomadas(n: int):
#     ui.send_message("pastillas_tomadas", {"cantidad": n})
# Bridge.provide("pastillas_tomadas", pastillas_tomadas)
#
# # y cambiar la última línea por:  App.run(user_loop=loop)
# ----------------------------------------------------------------------------

App.run()
