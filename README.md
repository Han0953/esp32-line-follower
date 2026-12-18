<div align="center">

<img src="docs/assets/banner.svg" alt="ESP32 Dual-Mode Line Follower - Tactile Industrial Controller" width="100%" />

<br />
<br />

![MCU](https://img.shields.io/badge/MCU-ESP32--WROOM--32U_38--Pin-16171A?style=flat-square&labelColor=E5E3DC&color=16171A)
![Firmware](https://img.shields.io/badge/Firmware-Rust_ESP--IDF-D9381E?style=flat-square&labelColor=E5E3DC&color=D9381E)
![App](https://img.shields.io/badge/Aplikasi-Flutter_LF_Controller-1E40AF?style=flat-square&labelColor=E5E3DC&color=1E40AF)
![Control Loop](https://img.shields.io/badge/Control_Loop-100_Hz_PID-15803D?style=flat-square&labelColor=E5E3DC&color=15803D)
![Telemetry](https://img.shields.io/badge/WebSocket-5_Hz_SoftAP-D97706?style=flat-square&labelColor=E5E3DC&color=D97706)

<p>
  <a href="#tampilan-aplikasi-kontrol"><strong>Tampilan Aplikasi</strong></a> &middot;
  <a href="#fitur-utama--mode-operasi"><strong>Fitur Utama</strong></a> &middot;
  <a href="#tema-desain-tactile-industrial"><strong>Tema Desain</strong></a> &middot;
  <a href="#arsitektur-sistem"><strong>Arsitektur</strong></a> &middot;
  <a href="#ringkasan-hardware--pinout"><strong>Wiring &amp; Pinout</strong></a> &middot;
  <a href="#panduan-build--flash"><strong>Build &amp; Flash</strong></a>
</p>

</div>

---

## Ringkasan Proyek

**`esp32-line-follower`** adalah purwarupa robot beroda dua (*2WD differential drive*) berbasis **ESP32-WROOM-32U (38-Pin + Antena Eksternal)** dengan dua mode operasi utama yang dikendalikan secara lokal tanpa koneksi internet:

- **Mode `AUTO` (Line Follower PID 100 Hz):** Membaca array sensor garis IR **TCRT5000 5-kanal** (`S1` s.d. `S5`) dengan kendali PID diskrit, kecepatan adaptif saat tikungan, dan *auto-stop* otomatis setelah `800 ms` apabila lintasan hilang.
- **Mode `MANUAL` (Kontrol Real-Time):** Kendali dua jempol berlatensi rendah melalui aplikasi Android native **`LF Controller`** (`app/`) maupun dashboard web cadangan tertanam (`web/`) lewat Wi-Fi SoftAP lokal (`ESP32-Robot-LF` / `192.168.4.1`) dan WebSocket.
- **Mode `STOP` (Keamanan Bawaan):** Setiap kali robot menyala, seluruh motor berada pada kondisi berhenti (`STOP`). Operator juga dapat beralih cepat antara `STOP` dan `AUTO` melalui **tombol fisik 3-pin (`GPIO 35`)** pada rangka robot.

---

## Tampilan Aplikasi Kontrol

Antarmuka kontrol utama menggunakan aplikasi **`LF Controller`** (`app/`, berbasis Flutter) yang dirancang dengan arah visual *Tactile Industrial Hardware Pendant* agar nyaman dioperasikan di ruang kelas maupun lintasan uji.

### 1. Mode Manual (Wajib Landscape - Kendali Dua Jempol)

Mode `MANUAL` menggunakan orientasi **Landscape penuh** untuk memisahkan zona ibu jari kiri (**Maju / Mundur**) dan ibu jari kanan (**Kiri / Kanan**) secara fisik tanpa elemen bertumpuk. Jika ponsel dipegang vertikal saat mode manual aktif, aplikasi otomatis menampilkan layar pengingat rotasi ke *landscape*.

<div align="center">
  <img src="docs/assets/app-manual-landscape.png" alt="LF Controller - Mode Manual Landscape" width="100%" />
  <br />
  <sub><strong>Mode Manual (Landscape):</strong> Panel kontrol dua jempol multi-touch, visualisasi 5 sensor IR real-time, pembacaan Error Garis &amp; PWM Motor Kiri/Kanan, slider Batas Kecepatan (default 80%), kontrol Lampu, tuning PID, serta tombol darurat <code>STOP</code>.</sub>
</div>

<br />

- **Multi-Touch Independen:** Zona throttle dan kemudi melacak *pointer* secara terpisah dengan *hit-slop* `14 px` dan umpan balik haptik ringan.
- **Heartbeat & Watchdog:** Aplikasi mengirim paket kontrol setiap `100 ms` saat tombol ditekan; bila koneksi terputus atau tombol dilepas selama `400 ms`, firmware ESP32 otomatis menghentikan kedua motor.
- **Dukungan Keyboard (Preview Desktop):** Mendukung `W/A/S/D`, tombol panah untuk arah, dan `Space` untuk *Emergency STOP*.

### 2. Halaman Awal (Pre-Flight) & Mode Otomatis

Berbeda dengan mode manual, halaman pembuka (*Pre-Flight*) dan mode `AUTO` mendukung orientasi **Portrait maupun Landscape**. Pada mode `AUTO`, tombol gerak manual disembunyikan agar layar fokus pada telemetri sensor, batas kecepatan adaptif, lampu, dan tuning PID.

<table>
  <thead>
    <tr>
      <th width="50%" align="center">Halaman Awal (Pre-Flight Gate)</th>
      <th width="50%" align="center">Mode Otomatis (Line Follower)</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center" valign="top">
        <img src="docs/assets/app-preflight.png" alt="LF Controller - Halaman Awal Pre-Flight" width="320" />
      </td>
      <td align="center" valign="top">
        <img src="docs/assets/app-auto-portrait.png" alt="LF Controller - Mode Otomatis Portrait" width="320" />
      </td>
    </tr>
    <tr>
      <td valign="top">
        <ul>
          <li>Status koneksi Wi-Fi SoftAP (<code>192.168.4.1</code>), tegangan baterai, dan status keamanan awal <code>Berhenti (STOP)</code>.</li>
          <li><strong>Android Auto-Bind Wi-Fi:</strong> Mengikat proses aplikasi ke Wi-Fi robot sehingga koneksi tetap lancar meski data seluler (4G/5G) aktif.</li>
          <li>Pilihan mode awal (<code>STOP</code>, <code>Manual</code>, <code>Otomatis</code>), sunting alamat IP, dan dialog <strong>Panduan Singkat</strong>.</li>
        </ul>
      </td>
      <td valign="top">
        <ul>
          <li>Bar vertikal <strong>5 Sensor Garis (<code>S1-S5</code>)</strong> menyala merah (<code>#D9381E</code>) saat mendeteksi garis hitam.</li>
          <li>Pembacaan angka monospace tabular untuk <code>Error Garis</code>, <code>Motor Kiri</code>, dan <code>Motor Kanan</code> pada <code>5 Hz</code>.</li>
          <li>Slider <strong>Batas Kecepatan Adaptif</strong> (otomatis menurunkan kecepatan hingga 25% saat tikungan tajam).</li>
        </ul>
      </td>
    </tr>
  </tbody>
</table>

### 3. Kontrol Pencahayaan (5 Pola Strobo) & Pengaturan PID

Dua panel *popover* cepat di bagian bawah konsol memungkinkan operator mengatur seluruh lampu robot dan mengkalibrasi parameter PID secara *live* tanpa keluar dari layar kontrol.

<table>
  <thead>
    <tr>
      <th width="50%" align="center">Kontrol Lampu &amp; 5 Pola Strobo</th>
      <th width="50%" align="center">Pengaturan &amp; Preset PID Real-Time</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center" valign="top">
        <img src="docs/assets/app-lights-popover.png" alt="LF Controller - Popover Kontrol Lampu" width="320" />
      </td>
      <td align="center" valign="top">
        <img src="docs/assets/app-pid-popover.png" alt="LF Controller - Popover Pengaturan PID" width="320" />
      </td>
    </tr>
    <tr>
      <td valign="top">
        <ul>
          <li><strong>3 Jalur Independen:</strong> <code>Lampu Depan</code> (LED Putih), <code>Lampu Belakang</code> (LED Merah), dan <code>Strobo Biru</code> (2 pin kiri/kanan terpisah).</li>
          <li><strong>5 Pola Strobo Non-Blocking:</strong> <code>Patroli</code>, <code>Bergantian</code>, <code>Cepat</code>, <code>Kilat</code>, dan <code>Silang</code>.</li>
          <li>Aksi cepat <code>Matikan Semua</code> dan <code>Semua ON</code> dalam satu ketukan.</li>
        </ul>
      </td>
      <td valign="top">
        <ul>
          <li><strong>Preset Siap Pakai:</strong> <code>Standar</code> (<code>35 / 0.5 / 14</code>), <code>Tikungan Tajam</code> (<code>48 / 0.8 / 22</code>), <code>Lintasan Lurus</code> (<code>26 / 0.3 / 10</code>), serta mode <code>Kustom</code>.</li>
          <li>Perubahan <code>Kp</code>, <code>Ki</code>, dan <code>Kd</code> langsung dikirim melalui WebSocket dan diterapkan ke loop PID <code>100 Hz</code> tanpa restart robot.</li>
        </ul>
      </td>
    </tr>
  </tbody>
</table>

---

## Fitur Utama & Mode Operasi

| Subsistem | Spesifikasi & Perilaku |
| :--- | :--- |
| **Kendali Otomatis (PID)** | Loop deterministik `100 Hz` (`10 ms`), sensor array 5-kanal berbobot `[-2, -1, 0, +1, +2]`, kecepatan adaptif tikungan, dan auto-stop `800 ms` jika garis hilang. |
| **Kendali Manual** | *Differential mixing* dua jempol, default batas PWM `80%`, *heartbeat* `100 ms`, dan *safety watchdog* `400 ms`. |
| **Tombol Fisik Mode** | Push-button 3-pin (`GPIO 35`, *Active-LOW*, *debounce* `50 ms`) untuk beralih cepat `STOP` <-> `AUTO` langsung dari bodi robot. |
| **Sistem Pencahayaan** | 2 LED Putih depan (`GPIO 22`), 2 LED Merah belakang (`GPIO 23`), dan 2 LED Biru strobo kiri/kanan independen dengan 5 pola kedip. |
| **Jaringan & Telemetri** | Wi-Fi SoftAP `ESP32-Robot-LF` (IP `192.168.4.1`), protokol JSON WebSocket pada `/ws`, siaran telemetri `5 Hz`, plus fallback dashboard web `< 50 KB` di flash ESP32. |
| **Proteksi Daya** | Suplai baterai 2S 18650 (`7.4V-8.4V`) via regulator `5V` L298N + kapasitor elektrolit `470-1000 uF / >= 16V` untuk meredam *brownout* saat motor start. |

---

## Tema Desain (Tactile Industrial)

Seluruh antarmuka proyek (`app/`, `web/`, dan dokumen ini) mengikuti kontrak [`agent/DESIGN_SYSTEM.md`](agent/DESIGN_SYSTEM.md) yang terinspirasi dari konsol perangkat keras industri (*Braun / Dieter Rams* & *Teenage Engineering*): permukaan *off-white* matte, kedalaman tombol fisik (*keycap bevel & shadow*), tipografi angka `tabular-nums`, 100% ikon vektor geometris tanpa emoji, serta warna aksen semantik yang disiplin.

<div align="center">
  <img src="docs/assets/palette-strip.svg" alt="Token Palet Warna Tactile Industrial" width="100%" />
</div>

---

## Arsitektur Sistem

```mermaid
flowchart LR
    subgraph Client["Aplikasi Kontrol"]
        APP["LF Controller (Flutter Android)"]
        WEB["Fallback Web Dashboard (Gzip < 50 KB)"]
    end

    subgraph ESP["ESP32-WROOM-32U (Rust / esp-idf-svc)"]
        AP["Wi-Fi SoftAP 192.168.4.1 & HTTP/WS Server"]
        STATE["Shared RobotState (Mutex + Watchdog 400ms)"]
        CTRL["Control Loop 100 Hz (PID + Mixing + Strobo + Button)"]
        TELE["Telemetry Broadcaster 5 Hz"]
    end

    subgraph HW["Perangkat Keras Robot 2WD"]
        IR["TCRT5000 5-Ch IR (GPIO 16,17,18,19,21)"]
        BTN["Tombol Fisik 3-Pin (GPIO 35)"]
        L298N["L298N Dual H-Bridge + 2x Motor DC"]
        LEDS["6x LED: Depan, Belakang, Strobo Biru"]
        BAT["Baterai 2S 18650 + Elko 470-1000uF"]
    end

    APP <-->|"WebSocket JSON (/ws)"| AP
    WEB <-->|"HTTP / WS"| AP
    AP <--> STATE
    STATE --> CTRL
    STATE --> TELE
    TELE --> AP
    IR --> CTRL
    BTN --> CTRL
    CTRL -->|"PWM 2 kHz + Arah"| L298N
    CTRL --> LEDS
    BAT -->|"7.4V-8.4V -> 5V Reg"| L298N
    L298N -->|"5V + Elko"| ESP
```

---

## Ringkasan Hardware & Pinout

Konfigurasi hardware menggunakan **ESP32 38-Pin dengan antena eksternal (`ESP32-WROOM-32U`)** di atas **38-Pin Expansion Board** (jumper `VCC` diatur ke **`3.3V`**).

> **Peringatan Keselamatan Perakitan:**
> 1. **Wajib pasang antena eksternal IPEX/U.FL** pada modul `ESP32-WROOM-32U` sebelum menyalakan daya.
> 2. **Lepas kabel `5V` dari L298N ke Expansion Board** setiap kali mencolokkan kabel USB ke PC/laptop.
> 3. **Dilarang memakai pin SPI Flash** (`SD0-SD3`, `CMD`, `CLK` / `GPIO 6-11`).

| Subsistem | Komponen | Pin ESP32 (38-Pin) | Catatan |
| :--- | :--- | :--- | :--- |
| **Motor Kiri** | L298N `ENA`, `IN1`, `IN2` | `GPIO 32`, `33`, `25` | Cabut jumper `ENA` di L298N; PWM 2 kHz |
| **Motor Kanan** | L298N `IN3`, `IN4`, `ENB` | `GPIO 26`, `27`, `14` | Cabut jumper `ENB` di L298N; PWM 2 kHz |
| **Sensor Garis** | TCRT5000 `OUT1` s.d. `OUT5` | `GPIO 16, 17, 18, 19, 21` | Suplai `VCC` ke `3.3V` (aman untuk input ESP32) |
| **Lampu Utama** | 2x LED Putih (Depan) / 2x LED Merah (Belakang) | `GPIO 22` / `GPIO 23` | Masing-masing seri resistor `220-330 Ohm` ke `GND` |
| **Lampu Strobo** | LED Biru Kiri / LED Biru Kanan | `GPIO 4` / `GPIO 2` | Masing-masing seri resistor `220-330 Ohm` ke `GND` |
| **Tombol Fisik** | Push-button 3-Pin (`VCC/GND/OUT`) | `GPIO 35` | `VCC` ke `3.3V`, Active-LOW toggle `STOP` <-> `AUTO` |
| **Monitor Baterai** | Pembagi Tegangan `20k / 10k` (Opsional) | `GPIO 34` (ADC) | Rentang aman `2S` (`6.6V-8.4V`) |
| **Anti-Brownout** | Kapasitor Elektrolit `470-1000 uF / >= 16V` | Rail `5V` & `GND` | Kaki panjang (`+`) ke `5V`, garis putih (`-`) ke `GND` |

Panduan pengkabelan lengkap langkah demi langkah tersedia di [`agent/HARDWARE_WIRING.md`](agent/HARDWARE_WIRING.md) dan dokumen cetak [`PANDUAN_WIRING_ROBOT.docx`](PANDUAN_WIRING_ROBOT.docx).

---

## Struktur Proyek

```text
esp32-line-follower/
├── agent/                      # Kontrak spesifikasi teknis, arsitektur, desain, & wiring
├── app/                        # Aplikasi kontroler Android native (Flutter / Dart - LF Controller)
├── docs/assets/                # Banner SVG, token palet, & tangkapan layar aplikasi
├── firmware/                   # Firmware Rust ESP32 (esp-idf-svc, PID 100 Hz, SoftAP, WS)
├── web/                        # Fallback dashboard web TypeScript + Vite (singlefile gzip < 50 KB)
└── PANDUAN_WIRING_ROBOT.docx   # Panduan perakitan & tabel wiring siap cetak
```

---

## Panduan Build & Flash

Selalu jalankan build `web/` terlebih dahulu sebelum kompilasi `firmware/` agar aset cadangan `web/dist/index.html.gz` terbaru ikut ditanam ke memori flash ESP32.

### 1. Build Fallback Web Dashboard (`web/`)

```bash
cd web
npm install
npm run build
```

Menghasilkan berkas terkompresi tunggal `web/dist/index.html.gz` (`< 50 KB`).

### 2. Build & Flash Firmware ESP32 (`firmware/`)

> Pastikan sakelar baterai dalam posisi **OFF** dan kabel `5V` dari L298N ke Expansion Board sudah **dilepas** sebelum menghubungkan USB.

```bash
cd firmware
cargo build --release
cargo espflash flash --release --monitor
```

Setelah selesai, nyalakan daya baterai dan pastikan log serial menampilkan `SoftAP aktif | SSID=ESP32-Robot-LF | IP=192.168.4.1`.

### 3. Build & Uji Aplikasi Android (`app/` - LF Controller)

```bash
cd app
flutter pub get
flutter analyze
flutter test

# Preview interaktif di browser Chrome (mendukung keyboard W/A/S/D, Panah, Space):
flutter run -d chrome

# Build APK Android release:
flutter build apk --release
```

Berkas APK hasil kompilasi tersedia di `app/build/app/outputs/flutter-apk/app-release.apk`. Detail struktur aplikasi dapat dilihat di [`app/README.md`](app/README.md).

---

## Cara Menggunakan Robot

1. Pastikan antena eksternal ESP32 terpasang dan baterai 2S terisi cukup (`> 7.4V`), lalu nyalakan sakelar utama.
2. Sambungkan Wi-Fi ponsel Android ke jaringan **`ESP32-Robot-LF`** (tanpa internet; jika muncul notifikasi *"Tetap terhubung"*, pilih ya).
3. Buka aplikasi **`LF Controller`**, pastikan indikator status berubah menjadi **Terhubung** (`192.168.4.1`), pilih mode awal (`STOP`, `Manual`, atau `Otomatis`), lalu tekan **Buka Kontrol**.
4. Untuk pengujian cepat di lintasan tanpa membuka aplikasi, tekan **tombol fisik (`GPIO 35`)** pada robot untuk memulai atau menghentikan mode `AUTO`.

---

## Referensi Dokumentasi

| Dokumen | Cakupan |
| :--- | :--- |
| [`agent/PRD.md`](agent/PRD.md) | Kebutuhan fungsional, skema JSON WebSocket, dan spesifikasi mode operasi |
| [`agent/ARCHITECTURE.md`](agent/ARCHITECTURE.md) | Topologi daya, pemetaan task FreeRTOS, dan *state machine* robot |
| [`agent/HARDWARE_WIRING.md`](agent/HARDWARE_WIRING.md) | Daftar komponen, tabel pinout 38-Pin, dan daftar periksa keamanan |
| [`agent/DESIGN_SYSTEM.md`](agent/DESIGN_SYSTEM.md) | Sistem desain *Tactile Industrial*, token warna, dan tipografi |
| [`agent/TECH_STACK.md`](agent/TECH_STACK.md) | Daftar pustaka yang diizinkan dan alur kompilasi proyek |
| [`agent/TODO.md`](agent/TODO.md) | Roadmap eksekusi proyek bertahap |
| [`app/README.md`](app/README.md) | Dokumentasi khusus aplikasi Android Flutter `LF Controller` |
| [`PANDUAN_WIRING_ROBOT.docx`](PANDUAN_WIRING_ROBOT.docx) | Panduan wiring dan pengkabelan format Microsoft Word |
