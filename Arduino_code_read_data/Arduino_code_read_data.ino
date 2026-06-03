#include <Wire.h>
#include "DHT.h"
#include "HX711.h"
#include <INA226_WE.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

// -----------------------------
// DHT22 (3 sensors)
// -----------------------------
#define DHTTYPE DHT22

#define DHT_PIN_1 4
#define DHT_PIN_2 5
#define DHT_PIN_3 3

DHT dht1(DHT_PIN_1, DHTTYPE);
DHT dht2(DHT_PIN_2, DHTTYPE);
DHT dht3(DHT_PIN_3, DHTTYPE);

// -----------------------------
// HX711
// -----------------------------
#define DT_PIN  6
#define SCK_PIN 7
HX711 scale;
float calibration_factor = -7050.0;

// -----------------------------
// INA226
// -----------------------------
#define INA226_ADDRESS 0x40
INA226_WE ina226(INA226_ADDRESS);

// -----------------------------
// OLED SSD1306
// -----------------------------
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET -1          // -1 = share Arduino reset pin
#define OLED_ADDRESS 0x3C      // common default; some modules use 0x3D
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

// -----------------------------
// Timing (no delay blocking)
// -----------------------------
unsigned long lastRead = 0;
const unsigned long interval = 2000; // ms

// -----------------------------
// Setup
// -----------------------------
void setup() {
  Serial.begin(9600);

  // I2C (needed by INA226 and OLED)
  Wire.begin();

  // DHT
  dht1.begin();
  dht2.begin();
  dht3.begin();

  // HX711
  scale.begin(DT_PIN, SCK_PIN);
  scale.set_scale();
  scale.tare();

  // OLED
  if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDRESS)) {
    Serial.println("SSD1306 not found!");
    // not fatal — continue without display
  } else {
    display.clearDisplay();
    display.setTextColor(SSD1306_WHITE);
    display.setTextSize(1);
    display.setCursor(0, 0);
    display.println("Absorption Toolbox");
    display.println("Initializing...");
    display.display();
  }

  // INA226
  if (!ina226.init()) {
    Serial.println("INA226 not found!");
    while (1);
  }

  ina226.setResistorRange(0.1, 1.3);
  ina226.setCorrectionFactor(0.93);
  ina226.setAverage(INA226_AVERAGE_16);
  ina226.setConversionTime(INA226_CONV_TIME_1100);

  // CSV header (VERY useful)
  Serial.println("Time(ms),T1(°C),H1(%),T2(°C),H2(%),T3(°C),H3(%),Weight(g),Voltage(V),Current(mA),Power(mW)");
}

// -----------------------------
// Read DHT helper
// -----------------------------
void readDHT(DHT &sensor, float &temp, float &humi) {
  temp = sensor.readTemperature();
  humi = sensor.readHumidity();

  if (isnan(temp) || isnan(humi)) {
    temp = -999;
    humi = -999;
  }
}

// -----------------------------
// OLED update helper
// -----------------------------
void updateDisplay(float weight, unsigned long elapsedMs) {
  display.clearDisplay();

  // Header
  display.setTextSize(1);
  display.setCursor(0, 0);
  display.println("Mass loss monitor");

  // Weight (large)
  display.setTextSize(2);
  display.setCursor(0, 18);
  if (weight <= -999) {
    display.println("HX711 ERR");
  } else {
    display.print(weight, 2);
    display.println(" g");
  }

  // Elapsed time (small, bottom)
  unsigned long s = elapsedMs / 1000UL;
  unsigned long m = s / 60UL;
  unsigned long h = m / 60UL;
  display.setTextSize(1);
  display.setCursor(0, 52);
  display.print("t = ");
  if (h < 10) display.print("0");
  display.print(h); display.print(":");
  if ((m % 60) < 10) display.print("0");
  display.print(m % 60); display.print(":");
  if ((s % 60) < 10) display.print("0");
  display.print(s % 60);

  display.display();
}

// -----------------------------
// Loop
// -----------------------------
void loop() {

  if (millis() - lastRead >= interval) {

    lastRead = millis();

    // -------------------------
    // DHT readings
    // -------------------------
    float t1, h1, t2, h2, t3, h3;
    readDHT(dht1, t1, h1);
    readDHT(dht2, t2, h2);
    readDHT(dht3, t3, h3);

    // -------------------------
    // HX711
    // -------------------------
    float weight = 0;
    if (scale.is_ready()) {
      scale.set_scale(calibration_factor);
      weight = scale.get_units(5);
    } else {
      weight = -999;
    }

    // -------------------------
    // INA226
    // -------------------------
    ina226.readAndClearFlags();

    float voltage = ina226.getBusVoltage_V();
    float current = ina226.getCurrent_mA();
    float power   = ina226.getBusPower();

    // -------------------------
    // OLED update
    // -------------------------
    updateDisplay(weight, millis());

    // -------------------------
    // Output (CSV format)
    // -------------------------
    Serial.print(millis());
    Serial.print(",");

    Serial.print(t1); Serial.print(","); Serial.print(h1); Serial.print(",");
    Serial.print(t2); Serial.print(","); Serial.print(h2); Serial.print(",");
    Serial.print(t3); Serial.print(","); Serial.print(h3); Serial.print(",");

    Serial.print(weight); Serial.print(",");

    Serial.print(voltage); Serial.print(",");
    Serial.print(current); Serial.print(",");
    Serial.println(power);
  }
}