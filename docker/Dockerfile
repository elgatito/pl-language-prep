# Local build environment for PL Test Preparation: Linux desktop + Android APK.
# Windows/macOS builds are impossible in a Linux container (CI builds Windows).
FROM ubuntu:24.04

ARG FLUTTER_VERSION=3.50.1
# Pinned to Flutter 3.50.1 FlutterExtension.kt (compileSdk 36, ndkVersion 28.2.13676358)
# (35/34: required by plugins; preinstalled so Gradle need not download at build time)
ARG CMDLINE_TOOLS=15859902
ARG CMDLINE_SHA256=4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583
ARG FLUTTER_SHA256=4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678
ARG ANDROID_PLATFORMS="36 35 34"
ARG BUILD_TOOLS=36.0.0
ARG NDK_VERSION=28.2.13676358
ARG UID=1000
ARG GID=1000

ENV DEBIAN_FRONTEND=noninteractive \
    FLUTTER_ROOT=/opt/flutter \
    ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 \
    CI=true \
    FLUTTER_SUPPRESS_ANALYTICS=true \
    PUB_CACHE=/home/dev/.pub-cache
ENV PATH=/opt/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:$PATH

# Same Linux deps as .github/workflows/release.yml, plus tooling (file: needed by appimagetool).
RUN apt-get update && apt-get install -y --no-install-recommends \
      clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev \
      git curl unzip xz-utils zip ca-certificates openjdk-17-jdk-headless \
      libglu1-mesa file \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory '*'

# Android SDK (world-writable so any runtime UID can let Gradle fetch extras).
RUN mkdir -p $ANDROID_HOME/cmdline-tools && cd /tmp \
    && curl -fsSLo cl.zip https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_TOOLS}_latest.zip \
    && echo "${CMDLINE_SHA256}  cl.zip" | sha256sum -c - \
    && unzip -q cl.zip && mv cmdline-tools $ANDROID_HOME/cmdline-tools/latest && rm cl.zip \
    && (yes | sdkmanager --licenses >/dev/null || true) \
    && sdkmanager "platform-tools" $(for p in ${ANDROID_PLATFORMS}; do printf "platforms;android-%s " $p; done) \
         "build-tools;${BUILD_TOOLS}" "ndk;${NDK_VERSION}" >/dev/null \
    && chmod -R a+rwX $ANDROID_HOME

# Flutter from the official tarball, precached for linux + android only.
RUN curl -fsSLo /tmp/f.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz \
    && echo "${FLUTTER_SHA256}  /tmp/f.tar.xz" | sha256sum -c - \
    && tar -xf /tmp/f.tar.xz -C /opt && rm /tmp/f.tar.xz \
    && flutter config --no-analytics --android-sdk $ANDROID_HOME >/dev/null \
    && flutter precache --linux --android \
    && chmod -R a+rwX /opt/flutter

# Host-matching user so files written into the mounted repo keep host ownership.
# (ubuntu:24.04 ships a uid-1000 "ubuntu" user; drop it first.)
RUN (userdel -r ubuntu 2>/dev/null || true) \
    && (getent group ${GID} >/dev/null || groupadd -g ${GID} dev) \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash dev \
    && mkdir -p /home/dev/.pub-cache /home/dev/.gradle /home/dev/.config /src \
    && chown -R ${UID}:${GID} /home/dev /src
USER dev
WORKDIR /src
