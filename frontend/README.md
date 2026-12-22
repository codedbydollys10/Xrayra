# Xrayra Frontend

Flutter frontend for the Xrayra radiology report generation prototype.

## Main Screens

- Login and local demonstration account registration
- Dashboard
- Chest X-ray upload and analysis
- Generated report and Grad-CAM heatmap
- Patient details
- PDF report preview and export

## Backend URL

The app reads its backend URL from a Dart define rather than a hardcoded deployment address.

Default Android Emulator URL:

```text
http://10.0.2.2:8000
```

Override the URL for a hosted backend:

```bash
flutter run --dart-define=API_BASE_URL=https://your-backend.example
```

For a physical Android phone on the same network:

```bash
flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LOCAL_IP:8000
```

## Run

```bash
flutter pub get
flutter run
```

If generated Android launcher files are missing in a fresh checkout, regenerate the Android platform scaffold first:

```bash
flutter create . --platforms=android
```

## Notes

The local login flow is for prototype demonstration only and is not production authentication. App screenshots are stored in the repository-level `screenshots/` folder.
