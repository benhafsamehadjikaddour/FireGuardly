# FireGuardly — Intelligent Fire Detection and Extinguishing System

FireGuardly is an academic IoT prototype developed as a Licence 3 project. It combines an ESP32-based sensor/actuator controller, an ESP32-CAM, a Flutter mobile application, and a Django REST API.

> **Safety notice:** This is an academic prototype, not a certified fire alarm or fire-suppression product. It must not replace certified detectors, alarms, sprinklers, extinguishers, or emergency procedures. Test only in a controlled, supervised environment.

## Repository structure

```text
FireGuardly/
├── backend/                 # Original Django REST API
├── mobile/                  # Original Flutter application
├── firmware/
│   ├── main_controller/     # Original main ESP32 controller sketch
│   └── esp32_cam/           # Original ESP32-CAM sketch
├── docs/
│   ├── original-materials/  # Supplied project notes, source dumps and hardware PDF
│   └── reference-screenshots/
└── README.md
```

## Main features represented in the supplied source

- Monitoring temperature, smoke, gas and flame sensors.
- Sending sensor readings to a Django REST API.
- Displaying sensor values and device status in the Flutter application.
- Controlling a water pump, ventilation fan and servo mechanism through the ESP32 controller.
- Camera streaming using ESP32-CAM.
- User-facing dashboard, alerts/history, charts, settings and emergency-related screens.

The exact behavior depends on the supplied firmware, backend configuration, Firebase project and physical wiring. See the original files in `docs/original-materials/` for the project notes and source snapshots.

## Technologies

- **Mobile:** Flutter / Dart, Firebase integrations.
- **Backend:** Python, Django, Django REST Framework.
- **Embedded:** ESP32, ESP32-CAM, Arduino framework and sensor/actuator libraries.

## Getting started

Follow [the local run guide](<AGENT FIXES/LOCAL_RUN_GUIDE.md>) for the tested Python and Flutter setup, emulator and device URLs, sample data, and local support messages.

Read [the audit report](<AGENT FIXES/AUDIT_REPORT.md>) for fixes and verification limits, and [the detailed changelog](<AGENT FIXES/DETAILED_CHANGELOG.md>) for file and line changes.

### ESP32 firmware

Open `firmware/main_controller/main_controller.ino` in Arduino IDE or PlatformIO and select the exact ESP32 board used by the project. Install the libraries referenced by the sketch and confirm all GPIO assignments and wiring before uploading.

### ESP32-CAM firmware

Open `firmware/esp32_cam/esp32_cam.ino`. Select the matching ESP32-CAM board profile (the original sketch selects AI Thinker) and configure the camera/network settings for your own setup.

## Original code preservation

The main controller and camera sketches in this repository were copied from the original text files supplied with the project and renamed to `.ino` for Arduino IDE recognition. The original source package has since received local-run fixes. The audit and changelog document those changes; the source dumps remain unchanged.

## Screenshots and documentation

The supplied screenshot images are annotated composite references, not clean direct screenshots of the running app. They are preserved under `docs/reference-screenshots/annotated-originals/`. The supplied hardware-components PDF and original project notes are preserved under `docs/original-materials/`.

## Security and configuration before publishing

- Real `.env` files and service-account private-key files are excluded from this repository. Create your own local configuration from `backend/.env.example`.
- Wi-Fi credentials in the published firmware/source snapshots have been replaced with placeholders. Set your own SSID and password locally before flashing the boards.
- `mobile/lib/mytoken.dart` is a safe placeholder: Firebase Cloud Messaging service-account tokens must be generated and used by a trusted backend, never embedded in a mobile application.
- Firebase client configuration files (`google-services.json` and `firebase_options.dart`) are application configuration, not service-account private keys. Before using your Firebase project, restrict API keys to the required Android/iOS apps and APIs in Firebase/Google Cloud settings. Replace these configuration files with your own project configuration if needed.
- If any real credential was previously committed or shared, revoke/rotate it. Removing it from the latest source does not invalidate the old credential or erase it from earlier Git history.

Do not commit `.env`, service-account JSON files, private keys, local database files, or real Wi-Fi passwords. The root `.gitignore` excludes common local secret/configuration files.

## Project status

The local-run audit supersedes the original packaging status. See `AGENT FIXES/AUDIT_REPORT.md` for the checks completed and the remaining device and hardware limits. Payments remain the original simulation; support and feedback now stay in the local Django database.
