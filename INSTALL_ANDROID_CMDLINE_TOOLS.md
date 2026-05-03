# Android Command Line Tools Installation Guide

## Problem Identified
The Gradle build is failing because the Android SDK cmdline-tools are missing from your Android SDK directory.

## Solution Steps

### 1. Download Command Line Tools
1. Visit: https://developer.android.com/studio#command-line-tools-only
2. Download the latest "Command line tools only" for Windows
3. Save the ZIP file to your Downloads folder

### 2. Extract and Install
1. Extract the downloaded ZIP file
2. You should get a folder named `cmdline-tools`
3. Copy this folder to your Android  SDK directory:
   ```
   C:\Users\My\AppData\Local\Android\sdk\cmdline-tools
   ```

### 3. Verify Installation
After copying, your Android SDK directory structure should look like:
```
C:\Users\My\AppData\Local\Android\sdk\
├── build-tools/
├── cmdline-tools/     ← NEW FOLDER
├── emulator/
├── extras/
├── licenses/
├── ndk/
├── platform-tools/
├── platforms/
├── sources/
├── system-images/
└── .knownPackages
```

### 4. Accept Android Licenses
After installing cmdline-tools, run:
```bash
flutter doctor --android-licenses
```
Accept all licenses by typing 'y' when prompted.

### 5. Verify Fix
Run flutter doctor again to confirm the issue is resolved:
```bash
flutter doctor -v
```

### 6. Try Building Again
Once cmdline-tools are installed and licenses are accepted, try building your APK:
```bash
flutter build apk --debug
```

## Alternative: Using Android Studio
If you prefer, you can also install the cmdline-tools through Android Studio:
1. Open Android Studio
2. Go to Tools → SDK Manager
3. Select "SDK Tools" tab
4. Check "Android SDK Command-line Tools (latest)"
5. Click Apply/OK to install

## Environment Variables
Ensure your environment variables are set correctly:
- `ANDROID_HOME`: `C:\Users\My\AppData\Local\Android\sdk`
- Add to PATH: `%ANDROID_HOME%\platform-tools` and `%ANDROID_HOME%\cmdline-tools\latest\bin`

After completing these steps, your Gradle build should work correctly and produce the APK file.
