/*
  Pastillero electrónico - lado MCU (Arduino UNO Q)

  Controla:
    - Servomotor: gira el pastillero a 8 posiciones (A..H)
    - Tira LED RGB (Steren, 12 V, ánodo común) mediante 3 MOSFET
    - Pantalla OLED NFP1315-157B (SSD1306 128x64, I2C)
    - Celda de carga 1 kg con amplificador HX711

  Recibe las órdenes desde Python (lado Linux) por el Router Bridge.
  La cuenta de pastillas tomadas se muestra SOLO en la pantalla OLED.

  Pinout:
    Servo señal ........ D9
    LED R (gate MOSFET)  D3
    LED G (gate MOSFET)  D5
    LED B (gate MOSFET)  D6
    HX711 DT ........... D7
    HX711 SCK .......... D8
    OLED SDA ........... SDA
    OLED SCL ........... SCL
*/

#include <Arduino_RouterBridge.h>
#include <Wire.h>
#include <U8g2lib.h>

// ---------------- Pines ----------------
const int PIN_SERVO  = 9;
const int PIN_LED_R  = 3;
const int PIN_LED_G  = 5;
const int PIN_LED_B  = 6;
const int PIN_HX_DT  = 7;
const int PIN_HX_SCK = 8;

// ---------------- Pantalla ----------------
const uint8_t OLED_DIRECCION = 0x3C;  // algunos módulos usan 0x3D
U8G2_SSD1306_128X64_NONAME_F_HW_I2C pantalla(U8G2_R0, U8X8_PIN_NONE);
bool pantallaOk = false;

// ---------------- Compartimentos ----------------
struct Compartimento {
  char letra;
  const char *color;
  uint8_t r, g, b;
  int angulo;
};

// 8 posiciones repartidas en los 180° del servo
const Compartimento COMPARTIMENTOS[8] = {
  {'A', "BLANCO",   255, 255, 255,   0},
  {'B', "MORADO",   140,   0, 255,  26},
  {'C', "AZUL",       0,   0, 255,  51},
  {'D', "ROJO",     255,   0,   0,  77},
  {'E', "VERDE",      0, 255,   0, 103},
  {'F', "AMARILLO", 255, 170,   0, 129},
  {'G', "NARANJA",  255,  50,   0, 154},
  {'H', "CYAN",       0, 255, 255, 180},
};
int compartimentoActual = -1;

// ---------------- Servo ----------------
// La librería Servo no genera pulsos en el UNO Q, así que el pulso se hace
// a mano: un pulso de 0.5-2.4 ms cada 20 ms.
const int SERVO_US_MIN = 544;    // pulso a 0°
const int SERVO_US_MAX = 2400;   // pulso a 180°
unsigned long ultimoPulsoServo = 0;
int anguloActual = 0;
int anguloObjetivo = 0;
unsigned long ultimoPasoServo = 0;
const unsigned long MS_POR_GRADO = 12;  // giro suave para no tirar pastillas

// ---------------- Celda de carga ----------------
// Factor = lecturas crudas por gramo. Calíbralo desde la página web
// ("Calibrar" con un peso conocido) y copia aquí el valor que aparezca en el monitor.
float factorEscala = 420.0;
long offsetCrudo = 0;

const float GRAMOS_POR_PASTILLA = 2.0;
const int   MAX_PASTILLAS_POR_TOMA = 10;   // cambios mayores se ignoran (levantar el pastillero, etc.)
const float TOLERANCIA_PASTILLA = 0.7;     // g: la diferencia debe parecer un número entero de pastillas
const float VARIACION_ESTABLE = 0.6;       // g: máx-mín permitido para considerar la lectura estable
const int   N_LECTURAS = 15;               // ~1.5 s a 10 lecturas/s del HX711

float lecturas[N_LECTURAS];
int idxLectura = 0;
int lecturasValidas = 0;

float pesoReferencia = 0;
bool  fijarReferencia = true;   // la próxima lectura estable será la referencia
int   pastillasTomadas = 0;

// ---------------- Imágenes ----------------
int imagenActual = 0;              // 0 = pantalla de estado
unsigned long imagenDesde = 0;
const unsigned long DURACION_IMAGEN = 6000;
bool redibujar = true;

// ---------------- Órdenes recibidas por el Bridge ----------------
// Los handlers solo guardan la orden; loop() la ejecuta.
volatile int  ordenPosicion = -1;
volatile int  ordenImagen = -1;
volatile bool ordenApagar = false;
volatile bool ordenTarar = false;
volatile int  ordenCalibrarGramos = 0;

void bridgePosicion(int indice) { if (indice >= 0 && indice < 8) ordenPosicion = indice; }
void bridgeImagen(int imagen)   { ordenImagen = imagen; }
void bridgeApagar()             { ordenApagar = true; }
void bridgeTarar()              { ordenTarar = true; }
void bridgeCalibrar(int gramos) { if (gramos > 0) ordenCalibrarGramos = gramos; }

/*
  ---------------- Wi-Fi (referencia) ----------------
  En el UNO Q el Wi-Fi lo maneja el lado Linux (Python), no este microcontrolador.
  Las órdenes del celular (app Flutter) llegarán por Wi-Fi a python/main.py y
  de ahí bajarán a este sketch con las mismas funciones del Bridge:
      Bridge.call("posicion", indice)   -> gira y cambia el color
      Bridge.call("imagen", n)          -> muestra una imagen
      Bridge.call("apagar")             -> apaga la tira
  Si en el futuro se quiere avisar al celular cuántas pastillas se tomaron,
  se puede enviar desde aquí hacia Python con:
      // Bridge.notify("pastillas_tomadas", pastillasTomadas);
  y en Python registrar: Bridge.provide("pastillas_tomadas", funcion)
*/

// ======================================================
// LED RGB
// ======================================================
void ponerColor(uint8_t r, uint8_t g, uint8_t b) {
  analogWrite(PIN_LED_R, r);
  analogWrite(PIN_LED_G, g);
  analogWrite(PIN_LED_B, b);
}

// ======================================================
// HX711 (lectura directa, canal A, ganancia 128)
// ======================================================
bool hxLeerCrudo(long &valor) {
  if (digitalRead(PIN_HX_DT) == HIGH) return false;  // dato aún no listo

  uint32_t v = 0;
  noInterrupts();
  for (int i = 0; i < 24; i++) {
    digitalWrite(PIN_HX_SCK, HIGH);
    delayMicroseconds(1);
    v = (v << 1) | (digitalRead(PIN_HX_DT) ? 1 : 0);
    digitalWrite(PIN_HX_SCK, LOW);
    delayMicroseconds(1);
  }
  // pulso 25: siguiente lectura en canal A, ganancia 128
  digitalWrite(PIN_HX_SCK, HIGH);
  delayMicroseconds(1);
  digitalWrite(PIN_HX_SCK, LOW);
  interrupts();

  if (v & 0x800000) v |= 0xFF000000;  // extensión de signo (24 bits)
  valor = (int32_t)v;
  return true;
}

long hxPromedioCrudo(int n) {
  long suma = 0;
  int leidas = 0;
  unsigned long t0 = millis();
  while (leidas < n && millis() - t0 < 3000) {
    long v;
    if (hxLeerCrudo(v)) { suma += v; leidas++; }
    else delay(5);
  }
  return leidas ? suma / leidas : 0;
}

void reiniciarFiltro() {
  lecturasValidas = 0;
  idxLectura = 0;
}

// Devuelve true y el peso promedio cuando las últimas lecturas son estables
bool pesoEstable(float &peso) {
  if (lecturasValidas < N_LECTURAS) return false;
  float mn = lecturas[0], mx = lecturas[0], suma = 0;
  for (int i = 0; i < N_LECTURAS; i++) {
    mn = min(mn, lecturas[i]);
    mx = max(mx, lecturas[i]);
    suma += lecturas[i];
  }
  if (mx - mn > VARIACION_ESTABLE) return false;  // se está moviendo / apoyando
  peso = suma / N_LECTURAS;
  return true;
}

void procesarPeso() {
  long crudo;
  if (!hxLeerCrudo(crudo)) return;

  lecturas[idxLectura] = (crudo - offsetCrudo) / factorEscala;
  idxLectura = (idxLectura + 1) % N_LECTURAS;
  if (lecturasValidas < N_LECTURAS) lecturasValidas++;

  float peso;
  if (!pesoEstable(peso)) return;

  if (fijarReferencia) {
    pesoReferencia = peso;
    pastillasTomadas = 0;
    fijarReferencia = false;
    redibujar = true;
    Serial.print("Referencia: ");
    Serial.print(peso, 1);
    Serial.println(" g");
    return;
  }

  float diferencia = pesoReferencia - peso;  // positivo = se quitó peso

  // Peso mayor que la referencia: alguien se apoya o empuja -> se ignora
  if (diferencia < -TOLERANCIA_PASTILLA) return;
  // Cambio demasiado grande: levantaron el pastillero, golpe, etc. -> se ignora
  if (diferencia > (MAX_PASTILLAS_POR_TOMA + 0.5) * GRAMOS_POR_PASTILLA) return;

  int pastillas = (int)roundf(diferencia / GRAMOS_POR_PASTILLA);
  // Debe parecer un número entero de pastillas; si no, es ruido o apoyo parcial
  if (fabsf(diferencia - pastillas * GRAMOS_POR_PASTILLA) > TOLERANCIA_PASTILLA) return;

  // La cuenta solo sube: un apoyo leve haría parecer que hay "más" pastillas
  if (pastillas > pastillasTomadas) {
    pastillasTomadas = pastillas;
    redibujar = true;
    Serial.print("Pastillas tomadas: ");
    Serial.println(pastillasTomadas);
  }
}

// ======================================================
// Pantalla
// ======================================================
// En U8g2 el texto se posiciona por su línea base (parte inferior)
void dibujarCaritaFeliz() {
  pantalla.drawDisc(64, 32, 30);
  pantalla.setDrawColor(0);
  pantalla.drawDisc(64, 38, 18);   // boca: media luna
  pantalla.setDrawColor(1);
  pantalla.drawDisc(64, 31, 18);
  pantalla.setDrawColor(0);
  pantalla.drawDisc(53, 22, 5);    // ojos
  pantalla.drawDisc(75, 22, 5);
  pantalla.setDrawColor(1);
}

void dibujarPastilla() {
  // cápsula: mitad rellena, mitad contorno
  pantalla.drawRFrame(24, 6, 80, 30, 14);
  pantalla.drawRBox(24, 6, 40, 30, 14);
  pantalla.drawBox(50, 6, 14, 30);
  // pastilla redonda pequeña
  pantalla.drawCircle(114, 21, 9);
  pantalla.drawLine(108, 27, 120, 15);
  pantalla.setFont(u8g2_font_6x10_tf);
  pantalla.drawStr(7, 54, "Hora de tu pastilla");
}

void dibujarPalomita() {
  for (int g = -2; g <= 2; g++) {
    pantalla.drawLine(30, 26 + g, 52, 46 + g);
    pantalla.drawLine(52, 46 + g, 98, 4 + g);
  }
  pantalla.setFont(u8g2_font_6x10_tf);
  pantalla.drawStr(37, 62, "Muy bien!");
}

void dibujarEstado() {
  pantalla.setFont(u8g2_font_6x10_tf);
  pantalla.setCursor(0, 9);
  if (compartimentoActual >= 0) {
    pantalla.print("Casilla ");
    pantalla.print(COMPARTIMENTOS[compartimentoActual].letra);
    pantalla.print(" - ");
    pantalla.print(COMPARTIMENTOS[compartimentoActual].color);
  } else {
    pantalla.print("Pastillero listo");
  }
  pantalla.drawHLine(0, 12, 128);

  pantalla.drawStr(0, 24, "Pastillas tomadas:");
  pantalla.setFont(u8g2_font_logisoso32_tn);
  if (fijarReferencia) {
    // esperando lectura estable
    pantalla.drawBox(48, 54, 6, 6);
    pantalla.drawBox(61, 54, 6, 6);
    pantalla.drawBox(74, 54, 6, 6);
  } else {
    pantalla.setCursor(pastillasTomadas >= 10 ? 44 : 54, 62);
    pantalla.print(pastillasTomadas);
  }
}

void actualizarPantalla() {
  if (!pantallaOk) return;
  if (imagenActual != 0 && millis() - imagenDesde > DURACION_IMAGEN) {
    imagenActual = 0;
    redibujar = true;
  }
  if (!redibujar) return;
  redibujar = false;

  pantalla.clearBuffer();
  pantalla.setDrawColor(1);
  switch (imagenActual) {
    case 1: dibujarCaritaFeliz(); break;
    case 2: dibujarPastilla(); break;
    case 3: dibujarPalomita(); break;
    default: dibujarEstado(); break;
  }
  pantalla.sendBuffer();
}

// ======================================================
// Órdenes
// ======================================================
void atenderOrdenes() {
  if (ordenPosicion >= 0) {
    int i = ordenPosicion;
    ordenPosicion = -1;
    compartimentoActual = i;
    anguloObjetivo = COMPARTIMENTOS[i].angulo;
    ponerColor(COMPARTIMENTOS[i].r, COMPARTIMENTOS[i].g, COMPARTIMENTOS[i].b);
    // nueva toma: la referencia se fija cuando el pastillero quede quieto
    fijarReferencia = true;
    reiniciarFiltro();
    redibujar = true;
    Serial.print("Posicion ");
    Serial.print(COMPARTIMENTOS[i].letra);
    Serial.print(" -> ");
    Serial.println(COMPARTIMENTOS[i].color);
  }

  if (ordenImagen >= 0) {
    imagenActual = ordenImagen;
    ordenImagen = -1;
    imagenDesde = millis();
    redibujar = true;
  }

  if (ordenApagar) {
    ordenApagar = false;
    ponerColor(0, 0, 0);
  }

  if (ordenTarar) {
    ordenTarar = false;
    offsetCrudo = hxPromedioCrudo(15);
    fijarReferencia = true;
    reiniciarFiltro();
    redibujar = true;
    Serial.println("Bascula tarada");
  }

  if (ordenCalibrarGramos > 0) {
    int gramos = ordenCalibrarGramos;
    ordenCalibrarGramos = 0;
    long crudo = hxPromedioCrudo(15);
    if (crudo != offsetCrudo) {
      factorEscala = (float)(crudo - offsetCrudo) / gramos;
      Serial.print("Nuevo factorEscala = ");
      Serial.println(factorEscala, 2);
    }
    fijarReferencia = true;
    reiniciarFiltro();
    redibujar = true;
  }
}

void moverServo() {
  if (anguloActual == anguloObjetivo) return;
  if (millis() - ultimoPasoServo < MS_POR_GRADO) return;
  ultimoPasoServo = millis();
  anguloActual += (anguloObjetivo > anguloActual) ? 1 : -1;
}

// Diagnóstico temporal: ancho de pulso real y periodo máximo entre pulsos
unsigned long diagAncho = 0, diagPeriodoMax = 0, diagDesde = 0;

void pulsoServo() {
  unsigned long ahora = micros();
  unsigned long periodo = ahora - ultimoPulsoServo;
  if (periodo < 20000) return;
  ultimoPulsoServo = ahora;
  if (periodo > diagPeriodoMax) diagPeriodoMax = periodo;

  unsigned long us = map(anguloActual, 0, 180, SERVO_US_MIN, SERVO_US_MAX);
  unsigned long t0 = micros();
  digitalWrite(PIN_SERVO, HIGH);
  while (micros() - t0 < us) { }   // espera activa: más precisa que delayMicroseconds
  digitalWrite(PIN_SERVO, LOW);
  diagAncho = micros() - t0;

  if (millis() - diagDesde > 3000) {
    diagDesde = millis();
    Bridge.notify("diag_servo", anguloActual, (int)diagAncho, (int)diagPeriodoMax);
    diagPeriodoMax = 0;
  }
}

// ======================================================
void setup() {
  Bridge.begin();
  Serial.begin(115200);

  pinMode(PIN_LED_R, OUTPUT);
  pinMode(PIN_LED_G, OUTPUT);
  pinMode(PIN_LED_B, OUTPUT);
  ponerColor(0, 0, 0);

  pinMode(PIN_HX_DT, INPUT);
  pinMode(PIN_HX_SCK, OUTPUT);
  digitalWrite(PIN_HX_SCK, LOW);

  pinMode(PIN_SERVO, OUTPUT);
  digitalWrite(PIN_SERVO, LOW);

  Wire.begin();
  Wire.beginTransmission(OLED_DIRECCION);
  pantallaOk = (Wire.endTransmission() == 0);
  if (pantallaOk) {
    pantalla.setI2CAddress(OLED_DIRECCION * 2);  // U8g2 usa la dirección de 8 bits
    pantalla.setBusClock(400000);  // refresco rápido para no retrasar los pulsos del servo
    pantalla.begin();
  } else {
    Serial.println("No se encontro la pantalla OLED");
  }

  // tara inicial: el pastillero debe estar sobre la celda, sin tocarlo
  delay(500);
  offsetCrudo = hxPromedioCrudo(15);

  Bridge.provide("posicion", bridgePosicion);
  Bridge.provide("imagen", bridgeImagen);
  Bridge.provide("apagar", bridgeApagar);
  Bridge.provide("tarar", bridgeTarar);
  Bridge.provide("calibrar", bridgeCalibrar);

  imagenActual = 1;  // carita feliz al encender
  imagenDesde = millis();
}

void loop() {
  atenderOrdenes();
  moverServo();
  pulsoServo();
  procesarPeso();
  actualizarPantalla();
  delay(2);
}
