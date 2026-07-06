# Design Document: Build Flutter Windows App via GitHub Actions

**Date:** 2026-07-06  
**Topic:** Exporting project for Windows system using GitHub Actions  
**Status:** Approved  

---

## 1. Goal
Export/build the Flutter application in `rapor/flutter_application_2026` for the Windows platform. Since compilation of Flutter Windows apps is only supported on a Windows host machine, and our local workspace is running on macOS, we will leverage a GitHub Actions workflow to build the project in the cloud on a Windows runner.

---

## 2. Approach & Trigger Strategy
We will implement a release-based and manual trigger strategy (Approach 2) to optimize GitHub Actions usage:
* **workflow_dispatch**: Allows manual execution of the build pipeline from the GitHub Actions tab.
* **push (tags)**: Automatically builds and packages the application when a version tag matching `v*` (e.g. `v1.0.0`) is pushed to the repository.

---

## 3. Workflow Specification
* **Runner**: `windows-latest`
* **Working Directory**: `rapor/flutter_application_2026`
* **Key Steps**:
  1. **Checkout Repository**: Pulls down the code.
  2. **Setup Flutter**: Installs Flutter SDK using the official `subosito/flutter-action` with caching enabled.
  3. **Install Dependencies**: Runs `flutter pub get` inside the workspace folder.
  4. **Enable Windows Desktop Support**: Runs `flutter config --enable-windows-desktop`.
  5. **Build Release Binaries**: Compiles the application via `flutter build windows --release`.
  6. **Archive Output**: Compresses the contents of the compiled release folder (`build/windows/x64/runner/Release/*`) into a single ZIP file (`engineering_report_app_windows.zip`).
  7. **Upload Artifacts**: Uploads the ZIP archive to GitHub Actions using `actions/upload-artifact@v4`.

---

## 4. Output Artifacts
* The primary output is a `.zip` archive containing:
  - `flutter_application_2026.exe` (the compiled executable)
  - `flutter_windows.dll` (Flutter engine runtime library)
  - All assets and font files in the `data/` subdirectory.
* This ZIP can be downloaded directly from the GitHub Actions run details and run on any compatible 64-bit Windows PC.
