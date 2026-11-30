# Development

## Prerequisites

- Flutter 3.50.1 (the version CI uses) if you build natively; or just Docker (Linux engine) and use the container below.
- Native builds: Linux needs `clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev` (clang is needed by `flutter_soloud`'s native build hook); Android needs JDK 17 and the Android SDK.

## Docker (Linux desktop + Android builds, no local toolchain)

```
./docker/build.sh image     # build the image (pl-test-prep-dev:3.50.1); other commands build it if missing
./docker/build.sh test      # flutter test
./docker/build.sh analyze   # flutter analyze
./docker/build.sh linux     # flutter build linux --release
./docker/build.sh apk       # flutter build apk --release, then --split-per-abi
./docker/build.sh shell     # interactive shell in the container
```

The repo is mounted at `/src`; the container user gets your UID/GID, so build output keeps your ownership. The pub and Gradle caches live in the named volumes `pl-test-prep-pub` and `pl-test-prep-gradle` (remove with `docker volume rm` to start clean).

Image size is about 7.2 GB (first build roughly 5 minutes). First `apk` run took about 4 minutes more for the Gradle/Maven downloads, later runs reuse the volumes. Gradle is capped at 3 GB heap in `build.sh` (the repo asks for 8 GB, which crashed the daemon on a 16 GB machine); give Docker at least 8 GB RAM.

Pinned in `docker/Dockerfile`: Ubuntu 24.04, OpenJDK 17, Flutter 3.50.1, Android command-line tools 15859902, platforms android-36/35/34 (plugins need the older ones), build-tools 36.0.0, NDK 28.2.13676358 (the values in Flutter 3.50.1's `FlutterExtension.kt`). When bumping Flutter, update those and the image tag in `docker/build.sh`.

Windows and macOS builds cannot run in a Linux container. Windows builds come from CI (`release.yml`) or a Windows machine: install Flutter 3.50.1 and Visual Studio 2022 with the "Desktop development with C++" workload, clone the repo, then `flutter run -d windows` (or `flutter build windows --release`).

Release builds from the container are debug-signed unless `android/key.properties` exists (see [Releasing](RELEASING.md)).

## Output locations

| Command | Output |
| --- | --- |
| `linux` | `build/linux/x64/release/bundle/` |
| `apk` | `build/app/outputs/flutter-apk/app-release.apk` and `app-{arm64-v8a,armeabi-v7a,x86_64}-release.apk` |

## Running on an Android phone

- Easiest: on a Windows host with Flutter installed and USB debugging enabled on the phone, `flutter run -d <device>`.
- From the container: install the APK with the host's `adb`, or enable Wireless debugging on the phone, pair with `adb pair <ip>:<port>` and `adb connect <ip>:<port>` inside `./docker/build.sh shell` (adb is in the image). Docker's default bridge network can reach the phone on your LAN, but USB devices are not visible in the container, and from WSL2 the phone may be unreachable unless WSL networking is mirrored; in that case use the Windows host's adb.
