# WatchAuth Flutter (backend-aligned)

This Flutter app is a minimal client for the `watchauth-backend` APIs. It targets **Android, iOS, Web, macOS, Linux, and Windows** from the same codebase.

## Run on Windows (desktop)

The project already includes `windows/`; behavior matches **macOS desktop** for networking (use `http://localhost:8080` when the backend runs on the same PC).

1. Install [Flutter for Windows](https://docs.flutter.dev/get-started/install/windows) and enable the desktop option:  
   `flutter config --enable-windows-desktop`
2. Install **Visual Studio 2022** with the workload **“Desktop development with C++”** (MSVC, Windows SDK) so the native runner can link.
3. From this folder:

```powershell
flutter pub get
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8080
```

If the API runs on another port (e.g. `8081`), use the same origin in `API_BASE_URL`.

To produce an `.exe`:

```powershell
flutter build windows --dart-define=API_BASE_URL=http://localhost:8080
```

**Tip:** Android emulator still needs `10.0.2.2` instead of `localhost`; Windows/macOS/Linux **desktop** does not.

## Configure backend URL

Set the base URL (no trailing slash) at runtime:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

For ngrok:

```bash
flutter run --dart-define=API_BASE_URL=https://xxxx.ngrok-free.app
```

## Offline demo (phone + laptop, no internet)

Use a **secondary phone’s mobile hotspot** as a local LAN (cellular data can be off):

1. Turn on hotspot on the spare phone.
2. Connect the **laptop** (backend) and **demo phone** (this app) to that Wi‑Fi.
3. On the laptop: start Docker + `watchauth-backend` (`.\run-dev.ps1`), then run `ipconfig` and note the hotspot adapter **IPv4** (often `192.168.43.x` or `192.168.137.x`).
4. Allow Windows Firewall for **port 8080** on private networks.
5. On this app’s **login screen**, set backend URL to `http://<laptop-ipv4>:8080` (saved on the device).
6. Test from the phone browser: `http://<laptop-ipv4>:8080/actuator/health` → `{"status":"UP"}`.

You can type `192.168.43.10:8080` without `http://` — private IPs are normalized to HTTP automatically.

## What it does

- Login: `POST /api/auth/login`
- Auto-refresh on 401: `POST /api/auth/refresh`
- List watches: `GET /api/watches`

## User-friendly errors

All API errors are converted into non-technical messages in `lib/core/user_friendly_error.dart`.

## Flutter docs

- [Flutter documentation](https://docs.flutter.dev/)
- [Windows desktop](https://docs.flutter.dev/platform-integration/desktop)
