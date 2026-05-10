# frontend

A new Flutter project.

## Camera permission on phone (Flutter Web)

If you open the web app from your phone using a LAN IP like `http://192.168.x.x:8080`,
Android Chrome treats it as an **insecure origin** and the camera will **not** prompt / work.
Browsers only allow camera access on a **secure context**:

- `https://...` (recommended)
- `http://localhost/...` (treated as secure by the browser)

### Dev option A (recommended): USB + ADB reverse

1. Connect your Android phone to the dev machine via USB and enable **USB debugging**.
2. Run:
   - `adb reverse tcp:8080 tcp:8080`

3. On the phone open:
   - `http://localhost:8080`

Now the browser should show the camera permission prompt and the scanner should work.

### Dev option B: Host over HTTPS

Serve the web app behind HTTPS (any reverse proxy is fine). The key requirement is:

- the page origin must be HTTPS (or localhost)

If you use a self-signed certificate, the phone must trust it before camera will work.

## Backend API base URL

The app calls the FastAPI backend using a compile-time define:

- `API_BASE_URL` (default: `http://localhost:8000`)

Example (local dev):

- `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000`

Example (phone on LAN):

- `flutter run -d chrome --dart-define=API_BASE_URL=http://192.168.1.10:8000`

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
