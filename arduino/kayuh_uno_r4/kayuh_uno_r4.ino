/*
 * Kayuh IoT — Arduino UNO R4 WiFi + LCD I2C 20x4 + Bluetooth BLE
 * ==============================================================
 * Fungsi:
 * - Menyiarkan Bluetooth BLE bernama "Kayuh-R4" agar bisa terhubung
 *   langsung ke aplikasi Kayuh di HP (Beranda > ikon Perangkat > Hubungkan).
 * - Menampilkan status koneksi Bluetooth di LCD I2C 20x4:
 *     - Belum terhubung -> "Status: Menunggu..."
 *     - Sudah terhubung -> "Status: TERHUBUNG!"
 *
 * Library yang dibutuhkan di Arduino IDE:
 * 1. ArduinoBLE          (bawaan / Library Manager)
 * 2. Arduino_LED_Matrix  (bawaan Board Package UNO R4 WiFi)
 * 3. LiquidCrystal_I2C   (install dari Library Manager: "LiquidCrystal I2C" by Frank de Brabander)
 *
 * Wiring LCD I2C 20x4 -> Arduino UNO R4 WiFi:
 * - GND -> GND
 * - VCC -> 5V
 * - SDA -> A4 (atau pin SDA di dekat AREF)
 * - SCL -> A5 (atau pin SCL di dekat AREF)
 */

#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ArduinoBLE.h>
#include <Arduino_LED_Matrix.h>

// Alamat I2C umum untuk LCD 20x4 (otomatis cek 0x27 lalu 0x3F saat setup)
LiquidCrystal_I2C* lcd = nullptr;
ArduinoLEDMatrix matrix;

// UUID Layanan & Karakteristik BLE Kayuh (cocok dengan KayuhBleService di Flutter)
const char* KAYUH_SERVICE_UUID = "19B10000-E8F2-537E-4F6C-D104768A1214";
const char* TELEMETRY_CHAR_UUID = "19B10001-E8F2-537E-4F6C-D104768A1214";
const char* COMMAND_CHAR_UUID = "19B10002-E8F2-537E-4F6C-D104768A1214";

BLEService kayuhService(KAYUH_SERVICE_UUID);
BLEStringCharacteristic telemetryChar(
    TELEMETRY_CHAR_UUID, BLERead | BLENotify, 128);
BLEStringCharacteristic commandChar(
    COMMAND_CHAR_UUID, BLEWrite, 32);

const uint32_t IKON_STANDBY[3]   = {0x00000000, 0x00060060, 0x00000000};
const uint32_t IKON_TERHUBUNG[3] = {0x06009006, 0x00900600, 0x90060000};

bool statusTerhubungSebelumnya = false;
int modeRekam = 0; // 0=Siap, 1=Merekam, 2=Jeda
unsigned long lastTelemetryMs = 0;

uint8_t cariAlamatLcd() {
  for (uint8_t addr : {0x27, 0x3F}) {
    Wire.beginTransmission(addr);
    if (Wire.endTransmission() == 0) {
      return addr;
    }
  }
  return 0x27;
}

void tampilkanLcd(bool terhubung) {
  if (!lcd) return;
  lcd->clear();

  // Baris 0: Judul
  lcd->setCursor(0, 0);
  lcd->print("  KAYUAH UNO R4     ");

  // Baris 1: Status utama
  lcd->setCursor(0, 1);
  if (terhubung) {
    lcd->print("Status: TERHUBUNG!  ");
  } else {
    lcd->print("Status: Menunggu... ");
  }

  // Baris 2: Info Bluetooth
  lcd->setCursor(0, 2);
  if (terhubung) {
    lcd->print("BLE Aktif: Terkoneksi");
  } else {
    lcd->print("Bluetooth: Kayuh-R4 ");
  }

  // Baris 3: Status perintah / petunjuk
  lcd->setCursor(0, 3);
  if (!terhubung) {
    lcd->print("Hubungkan lewat App ");
  } else if (modeRekam == 1) {
    lcd->print("Mode: Merekam Rute  ");
  } else if (modeRekam == 2) {
    lcd->print("Mode: Dijeda        ");
  } else {
    lcd->print("Mode: Siap          ");
  }
}

void setup() {
  Serial.begin(115200);
  Wire.begin();

  uint8_t addr = cariAlamatLcd();
  lcd = new LiquidCrystal_I2C(addr, 20, 4);
  lcd->init();
  lcd->backlight();

  matrix.begin();
  matrix.loadFrame(IKON_STANDBY);

  if (!BLE.begin()) {
    Serial.println("Gagal menginisialisasi BLE!");
    lcd->clear();
    lcd->setCursor(0, 0);
    lcd->print("ERROR BLE UNO R4");
    while (1) {
      delay(500);
    }
  }

  BLE.setLocalName("Kayuh-R4");
  BLE.setDeviceName("Kayuh-R4");
  BLE.setAdvertisedService(kayuhService);

  kayuhService.addCharacteristic(telemetryChar);
  kayuhService.addCharacteristic(commandChar);
  BLE.addService(kayuhService);

  telemetryChar.writeValue("{\"bat\":100,\"sats\":0,\"rec\":0}");
  BLE.advertise();

  tampilkanLcd(false);
  Serial.print("LCD I2C ditemukan di 0x");
  Serial.println(addr, HEX);
  Serial.println("BLE Kayuh-R4 aktif. Menunggu koneksi dari HP...");
}

void loop() {
  BLE.poll();

  bool terhubungSekarang = BLE.connected();
  if (terhubungSekarang != statusTerhubungSebelumnya) {
    statusTerhubungSebelumnya = terhubungSekarang;
    if (!terhubungSekarang) {
      modeRekam = 0;
    }
    tampilkanLcd(terhubungSekarang);
    matrix.loadFrame(terhubungSekarang ? IKON_TERHUBUNG : IKON_STANDBY);
    Serial.println(terhubungSekarang ? "BLE TERHUBUNG!" : "BLE TERPUTUS.");
  }

  // Cek perintah dari aplikasi HP (START / PAUSE / RESUME / STOP)
  if (commandChar.written()) {
    String cmd = commandChar.value();
    cmd.trim();
    cmd.toUpperCase();
    Serial.print("Perintah diterima: ");
    Serial.println(cmd);

    if (cmd == "START" || cmd == "RESUME") {
      modeRekam = 1;
    } else if (cmd == "PAUSE") {
      modeRekam = 2;
    } else if (cmd == "STOP") {
      modeRekam = 0;
    }
    tampilkanLcd(terhubungSekarang);
  }

  // Kirim status berkala setiap 1 detik saat terhubung
  unsigned long now = millis();
  if (terhubungSekarang && now - lastTelemetryMs >= 1000) {
    lastTelemetryMs = now;
    String json = "{\"bat\":100,\"sats\":0,\"rec\":" + String(modeRekam) + "}";
    telemetryChar.writeValue(json);
  }
}
