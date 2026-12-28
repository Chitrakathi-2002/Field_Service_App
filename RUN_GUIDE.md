# `Field_Service_App` — Run & Troubleshooting Guide

This guide explains how to run **FIELD SERVICE** (`Field_Service_App`) on **Android Emulator**, **Chrome (Web)**, **Windows Desktop**, and a **USB-Connected Physical Android Phone**, with **expected command outputs** and troubleshooting steps.

> **Configuration:** The app gets its settings from a file in `env/`, chosen in the run command. The backend reads the workspace-root `.env`. Everything in `env/` ends up inside the app, so never put a password or secret there.
>
> | File | For |
> |---|---|
> | `env/chrome.json` | Chrome and Windows desktop |
> | `env/local_usb.json` | A phone on a USB cable |
> | `env/emulator.json` | Android emulator |
> | `env/local_wifi.json` | A phone on the same Wi-Fi: your own copy of `env/local_wifi.example.json`, not in git |
>
> Run the commands from the `Field_Service_App` folder. After changing a file, stop the app and run it again; hot reload does not pick it up. Do not build a release from these files: they point to your own PC.
>
> In VS Code, open the `Field_Service_App` folder, choose **Chrome**, **USB phone** or **Emulator** under Run and Debug, and press F5. The older `tool/run_flutter.ps1` still works.

---

## 1. Prerequisites

1. **Start `Field_Service_API` first** (see `Field_Service_API/RUN_GUIDE.md`) so the backend is running on port `8000` and connected to your Supabase PostgreSQL (or local SQLite) database.
2. **Install Flutter packages:**
   ```powershell
   cd "c:\workspace\FlutterDev\project\office\Field_Service\Field_Service_App"
   flutter pub get
   ```
   **Expected Output (short):**
   ```text
   Resolving dependencies...
   Got dependencies!
   ```

---

## 2. Running on Each Platform

### A. Android Emulator
Android emulators reach the PC at `10.0.2.2`, which is the address in `env/emulator.json`.

1. List & launch an emulator:
   ```powershell
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```
2. Run the app:
   ```powershell
   flutter run -d emulator-5554 --dart-define-from-file=env/emulator.json
   ```
**Expected Output (short):**
```text
Launching lib\main.dart on sdk gphone64 x86 64 in debug mode...
Running Gradle task 'assembleDebug'...
√ Built build\app\outputs\flutter-apk\app-debug.apk
Syncing files to device...
Flutter run key commands.
```
You will see the **FIELD SERVICE** login screen on the emulator.

---

### B. Google Chrome (Web)
`web_dev_config.yaml` fixes the port to 8090. For the links in password-reset emails to open the app, set `PUBLIC_APP_URL=http://localhost:8090` in the workspace `.env` and recreate the backend containers. To see another colour theme, add `--dart-define=APP_THEME=v1`.

```powershell
flutter run -d chrome --dart-define-from-file=env/chrome.json
```
**Expected Output (short):**
```text
Launching lib\main.dart on Chrome in debug mode...
Waiting for connection from debug service on Chrome...
Debug service listening on ws://127.0.0.1:...
```
Chrome opens automatically at `http://localhost:8090` showing the **FIELD SERVICE** login screen.

*(To open the app in a browser yourself: `flutter run -d web-server --dart-define-from-file=env/chrome.json`, then `http://localhost:8090`.)*

---

### C. Windows Desktop
```powershell
flutter run -d windows --dart-define-from-file=env/chrome.json
```
**Expected Output (short):**
```text
Launching lib\main.dart on Windows in debug mode...
Building Windows application...
√ Built build\windows\x64\runner\Debug\field_service_app.exe
```
The **FIELD SERVICE** desktop window opens automatically.

---

### D. Physical Android Phone via USB

1. **Enable USB Debugging on your phone:**
   - **Settings → About phone** → tap **Build number** 7 times.
   - **Settings → Developer options** → enable **USB debugging**.
   - Connect via USB cable and tap **Allow** on the *"Allow USB debugging?"* prompt.

2. **Verify your phone is detected:**
   ```powershell
   flutter devices
   ```
   **Expected Output (short):**
   ```text
   Found 1 connected device:
     <Phone Model> (mobile) • <device_id> • android-arm64 • Android ...
   ```

3. **Connect & Run:**
   - **Method 1 — USB Port Forwarding (Recommended, works without Wi-Fi):**
     ```powershell
     adb reverse tcp:8000 tcp:8000
     ```
     **Expected Output:** `8000` (or empty exit code `0`). Repeat this after unplugging the cable or restarting the phone.
     Then run:
     ```powershell
     flutter run -d <device_id> --dart-define-from-file=env/local_usb.json
     ```
     **Expected Output (short):**
     ```text
     √ Built build\app\outputs\flutter-apk\app-debug.apk
     Installing build\app\outputs\flutter-apk\app-debug.apk...
     ```

   - **Method 2 — Same Wi-Fi / LAN IP:**
     1. Run `ipconfig` on your PC to get your IPv4 address (e.g., `192.168.1.25`).
     2. Let the backend accept other devices: `API_BIND=0.0.0.0` in the workspace `.env` for Docker, or `--host 0.0.0.0` for uvicorn. Allow port `8000` in Windows Firewall.
     3. Copy `env/local_wifi.example.json` to `env/local_wifi.json` and put your IP in it.
     4. Run:
        ```powershell
        flutter run -d <device_id> --dart-define-from-file=env/local_wifi.json
        ```

---

## 3. Test Accounts (All 3 Roles)

| Role | Email | Password |
|---|---|---|
| **Sales Administrator** | `admin@fieldservice.com` | `Admin@123` |
| **Sales Supervisor** | `supervisor@fieldservice.com` | `Supervisor@123` |
| **Field Sales Executive** | `exec@fieldservice.com` | `Exec@123` |

---

## 4. Code Quality & Test Verification

```powershell
flutter analyze
```
**Expected Output:** `No issues found!`

```powershell
flutter test
```
**Expected Output (short):**
```text
00:02 +3: All tests passed!
```

---

## 5. Common Issues & Solutions

| Issue | Cause | Solution |
|---|---|---|
| `Network error` / `Connection refused` on **Android Emulator** | Backend not running, or the wrong env file | Start the API on port `8000` and use `env/emulator.json` |
| `XMLHttpRequest error` / CORS blocked in **Chrome** | Backend not running, or its `APP_ENV` is not `development` | Open `http://127.0.0.1:8000/docs`; in development every `localhost` port is allowed |
| Chrome shows another project, or port `8090` is in use | Another program uses the port | Add `--web-port 8095` |
| More than one device in `adb` | An emulator runs next to the phone | `adb -d reverse tcp:8000 tcp:8000` picks the USB phone |
| `Connection refused` on **USB Phone** | USB disconnected (clears `adb reverse`) or Windows Firewall blocked port `8000` | Re-run `adb reverse tcp:8000 tcp:8000` or allow TCP port `8000` in Windows Defender Firewall |
| `adb` not recognized in PowerShell | Android `platform-tools` not in `PATH` | Run `$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe reverse tcp:8000 tcp:8000` |
| `No devices found` for USB phone | Charge-only cable or USB debugging disabled | Use a data USB cable, set USB mode to **File Transfer (MTP)**, and accept the phone's RSA prompt |
| `flutter run -d windows` fails with CMake/Visual Studio error | Missing "Desktop development with C++" workload | Open Visual Studio Installer → install **Desktop development with C++** |
| Old logo / theme / code still showing | Stale Flutter build cache | Run `flutter clean; flutter pub get` and launch again |
