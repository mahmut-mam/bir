# Build Flutter Windows App Implementation Plan

> **For Antigravity:** REQUIRED WORKFLOW: Use `.agent/workflows/execute-plan.md` to execute this plan in single-flow mode.

**Goal:** Create a GitHub Actions workflow to compile and archive the Flutter Windows application automatically on a Windows runner when triggered manually or via a version tag.

**Architecture:** A GitHub Actions workflow running on `windows-latest` that pulls the repository, installs the Flutter SDK, builds the Windows application, compresses all release files to a ZIP archive, and uploads it as an artifact.

**Tech Stack:** GitHub Actions, Flutter, PowerShell

---

### Task 1: Create GitHub Actions Workflow File

**Files:**
- Create: [.github/workflows/build_windows.yml](file:///Users/mahmutmahli/Desktop/bir/.github/workflows/build_windows.yml)

**Step 1: Create the workflow file**
Write the following contents to `.github/workflows/build_windows.yml`:

```yaml
name: Build Flutter Windows App

on:
  workflow_dispatch:
  push:
    tags:
      - 'v*'

jobs:
  build:
    runs-on: windows-latest

    defaults:
      run:
        working-directory: rapor/flutter_application_2026

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: 'stable'
          cache: true

      - name: Install dependencies
        run: flutter pub get

      - name: Enable Windows support
        run: flutter config --enable-windows-desktop

      - name: Build Windows
        run: flutter build windows --release

      - name: Archive build artifacts
        run: |
          powershell Compress-Archive -Path build\windows\x64\runner\Release\* -DestinationPath build\windows\engineering_report_app_windows.zip

      - name: Upload Build Artifact
        uses: actions/upload-artifact@v4
        with:
          name: engineering-report-app-windows
          path: rapor/flutter_application_2026/build/windows/engineering_report_app_windows.zip
```

**Step 2: Commit workflow file**
Run:
```bash
git add .github/workflows/build_windows.yml
git commit -m "feat: add github actions workflow for building windows app"
```
Expected: Success commit.
