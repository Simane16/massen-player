name: APK MY-S

on:
  workflow_dispatch:
  push:
    branches: [ main, master ]
    paths:
      - 'create-mys-project.sh'
      - '.github/workflows/build-apk.yml'

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Set up Android SDK
        uses: android-actions/setup-android@v3

      - name: Accept Android SDK licenses
        run: yes | sdkmanager --licenses || true

      - name: Install SDK components
        run: sdkmanager "platforms;android-34" "build-tools;34.0.0" "platform-tools"

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.2'

      - name: Generate MY-S project
        run: bash create-mys-project.sh

      - name: Build debug APK
        run: gradle assembleDebug --no-daemon --stacktrace
        working-directory: MY-S

      - name: Verify APK exists
        run: |
          if [ ! -f "MY-S/app/build/outputs/apk/debug/app-debug.apk" ]; then
            echo "❌ APK not found"
            ls -la MY-S/app/build/outputs/apk/debug/ || true
            exit 1
          fi
          ls -lh MY-S/app/build/outputs/apk/debug/app-debug.apk

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: MY-S-apk
          path: MY-S/app/build/outputs/apk/debug/app-debug.apk
          if-no-files-found: error
          retention-days: 30
