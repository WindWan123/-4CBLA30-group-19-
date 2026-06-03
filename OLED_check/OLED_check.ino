#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET    -1      // -1 = share Arduino reset
#define OLED_ADDRESS  0x3C    // try 0x3D if blank

Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

void setup() {
  Serial.begin(9600);
  Wire.begin();

  // --- quick I2C scan ---
  Serial.println("Scanning I2C...");
  byte count = 0;
  for (byte a = 1; a < 127; a++) {
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) {
      Serial.print("Found device at 0x");
      Serial.println(a, HEX);
      count++;
    }
  }
  if (count == 0) Serial.println("No I2C devices found - check wiring!");

  // --- OLED init ---
  if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDRESS)) {
    Serial.println("SSD1306 not found at this address!");
    while (1);   // stop here so you notice
  }

  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(2);
  display.setCursor(0, 0);
  display.println("OLED OK");
  display.setTextSize(1);
  display.setCursor(0, 30);
  display.println("Display working!");
  display.display();
  delay(2000);
}

void loop() {
  static unsigned long n = 0;

  display.clearDisplay();
  display.setTextSize(1);
  display.setCursor(0, 0);
  display.println("Counter test");
  display.setTextSize(3);
  display.setCursor(0, 25);
  display.println(n);
  display.display();

  n++;
  delay(1000);
}