# `Field_Service_App` — Run & Troubleshooting Guide

This guide explains how to run **FIELD SERVICE** (`Field_Service_App`) on **Android Emulator**, **Chrome (Web)**, **Windows Desktop**, and a **USB-Connected Physical Android Phone**, with **expected command outputs** and troubleshooting steps.

> **Architecture Note (Supabase):** `Field_Service_App` **never** connects directly to Supabase. All authentication, RBAC, and Supabase PostgreSQL operations go through `Field_Service_API` (`API_BASE_URL`).

---

## 1. Prerequisites

1. **Start `Field_Service_API` first** (see `Field_Service_API/RUN_GUIDE.md`) so the backend is running on port `8000` and connected to your Supabase PostgreSQL (or local SQLite) database.
2. **Install Flutter packages:**
   ```powershell
   cd "c:\workspace\FlutterDev\project\practice\sales app\Field_Service_App"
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
Android Emulators map your PC's `127.0.0.1` to `10.0.2.2` (already the default in `AppConfig.apiBaseUrl`).

1. List & launch an emulator:
   ```powershell
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```
2. Run the app:
   ```powershell
   flutter run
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
Pass `127.0.0.1:8000/api/v1` and a fixed `--web-port 8080` (matching `CORS_ORIGINS` in `Field_Service_API/.env`):

```powershell
flutter run -d chrome --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```
**Expected Output (short):**
```text
Launching lib\main.dart on Chrome in debug mode...
Waiting for connection from debug service on Chrome...
Debug service listening on ws://127.0.0.1:...
```
Chrome opens automatically at `http://localhost:8080` showing the **FIELD SERVICE** login screen.

*(Alternative headless web server: `flutter run -d web-server --web-port 8080 --web-hostname 127.0.0.1 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` → open `http://127.0.0.1:8080` manually.)*

---

### C. Windows Desktop
```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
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
     **Expected Output:** `8000` (or empty exit code `0`).
     Then run:
     ```powershell
     flutter run -d <device_id> --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
     ```
     **Expected Output (short):**
     ```text
     √ Built build\app\outputs\flutter-apk\app-debug.apk
     Installing build\app\outputs\flutter-apk\app-debug.apk...
     ```

   - **Method 2 — Same Wi-Fi / LAN IP:**
     1. Run `ipconfig` on your PC to get your IPv4 address (e.g., `192.168.1.25`).
     2. Ensure `Field_Service_API` is started with `--host 0.0.0.0`.
     3. Run:
        ```powershell
        flutter run -d <device_id> --dart-define=API_BASE_URL=http://192.168.1.25:8000/api/v1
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
| `Network error` / `Connection refused` on **Android Emulator** | Backend not running, or `127.0.0.1` used instead of `10.0.2.2` | Start `uvicorn` on port `8000` and omit `--dart-define` on Emulator (defaults to `10.0.2.2:8000/api/v1`) |
| `XMLHttpRequest error` / CORS blocked in **Chrome** | Random web port or missing origin in backend `.env` | Always pass `--web-port 8080` and add `http://localhost:8080,http://127.0.0.1:8080` to `Field_Service_API/.env` `CORS_ORIGINS` |
| `Connection refused` on **USB Phone** | USB disconnected (clears `adb reverse`) or Windows Firewall blocked port `8000` | Re-run `adb reverse tcp:8000 tcp:8000` or allow TCP port `8000` in Windows Defender Firewall |
| `adb` not recognized in PowerShell | Android `platform-tools` not in `PATH` | Run `$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe reverse tcp:8000 tcp:8000` |
| `No devices found` for USB phone | Charge-only cable or USB debugging disabled | Use a data USB cable, set USB mode to **File Transfer (MTP)**, and accept the phone's RSA prompt |
| `flutter run -d windows` fails with CMake/Visual Studio error | Missing "Desktop development with C++" workload | Open Visual Studio Installer → install **Desktop development with C++** |
| Old logo / theme / code still showing | Stale Flutter build cache | Run `flutter clean; flutter pub get` and launch again |
