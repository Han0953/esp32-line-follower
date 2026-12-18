# LF Controller (`app/`)

Aplikasi kontroler native Android (dan pratinjau browser Chrome) berbasis **Flutter / Dart** untuk robot **ESP32 Dual-Mode Line Follower** (`esp32-line-follower`). Berkomunikasi langsung ke endpoint WebSocket ESP32 (`ws://192.168.4.1/ws`) menggunakan kontrak JSON yang 100% identik dengan dashboard web (`web/`) dan firmware Rust (`firmware/`).

## Fitur Utama

- **Android Auto-Bind Wi-Fi SoftAP:** Mengikat proses aplikasi ke jaringan Wi-Fi lokal robot (`ConnectivityManager.bindProcessToNetwork`) sehingga koneksi ke `192.168.4.1` tetap berjalan lancar meskipun data seluler (4G/5G) aktif.
- **Kontrol Dua Jempol Multi-Touch:** Zona kiri (`MAJU`/`MUNDUR`) dan zona kanan (`KIRI`/`KANAN`) memakai raw `Listener` dengan pelacakan `pointerId` terpisah, *hit-slop* $14\text{ px}$, haptik ringan, dan *heartbeat* $100\text{ ms}$ untuk menjaga *watchdog* $400\text{ ms}$ ESP32.
- **Telemetri & Tuning Real-Time:** Visualizer 5 sensor garis (`S1..S5`), pembacaan `line_error`, PWM motor L/R, tegangan baterai, slider batas PWM adaptif, kontrol 3 lampu + 5 pola strobo, dan tuning PID (`Standar`, `Tikungan Tajam`, `Lintasan Lurus`, atau `Kustom`).
- **Tactile UI & Motion:** Palet *off-white/off-black* sesuai `DESIGN_SYSTEM.md`, 100% ikon vektor `CustomPainter` tanpa emoji, intro splash *Hero morph* ke badge Home, transisi sequential anti-overlap, serta *Portrait Guard* otomatis pada mode `MANUAL`.

## Struktur File Utama

```text
app/
├── android/app/src/main/
│   ├── AndroidManifest.xml
│   └── kotlin/com/esp32/lf_controller/MainActivity.kt
├── lib/
│   ├── main.dart                     # Entry point, RobotShell, navigasi & lifecycle
│   ├── theme/app_theme.dart          # Token warna, tipografi tabular, & kurva animasi
│   ├── models/robot_models.dart      # Model mode, preset PID, JSON & validasi host
│   ├── services/
│   │   ├── robot_socket.dart         # WebSocket client (heartbeat 100ms + reconnect)
│   │   └── wifi_binder.dart          # Bridge MethodChannel Wi-Fi Android
│   ├── screens/
│   │   ├── preflight_screen.dart     # Layar Home / Pre-Flight + edit IP
│   │   └── cockpit_screen.dart       # Layar Kontrol / Cockpit adaptif
│   └── widgets/
│       ├── intro_splash.dart         # RobotEmblem + animasi intro Hero morph
│       ├── tactile_controls.dart     # Komponen tombol, slider, & transisi sequential
│       ├── dual_thumb_pad.dart       # Pad kontrol dua jempol multi-touch
│       ├── popovers.dart             # Popover Lampu, PID, & dialog panduan
│       └── app_icons.dart            # Ikon vektor geometris CustomPainter
└── test/
    └── robot_models_test.dart        # Unit & widget tests (layout + regresi animasi)
```

## Perintah Pengembangan & Build

```bash
cd app
flutter pub get

# Analisis statis & pengujian:
flutter analyze
flutter test

# Preview cepat di browser Chrome (mendukung keyboard W/A/S/D, Panah, Space):
flutter run -d chrome

# Build APK Android release:
flutter build apk --release
```

Output APK release dihasilkan di `app/build/app/outputs/flutter-apk/app-release.apk`.
