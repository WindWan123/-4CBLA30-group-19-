#include <Wire.h>
#include "DHT.h"
#include "HX711.h"
#include <INA226_WE.h>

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
#define DT_PIN  1
#define SCK_PIN 2
HX711 scale;
float calibration_factor = -7050.0;

// -----------------------------
// INA226
// -----------------------------
#define INA226_ADDRESS 0x40
INA226_WE ina226(INA226_ADDRESS);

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

  // DHT
  dht1.begin();
  dht2.begin();
  dht3.begin();

  // HX711
  scale.begin(DT_PIN, SCK_PIN);
  scale.set_scale();
  scale.tare();

  // INA226
  Wire.begin();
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