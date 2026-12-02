#!/usr/bin/env bash
# Usage: ./docker/build.sh image|test|analyze|linux|appimage|apk|shell
set -euo pipefail

IMAGE=pl-test-prep-dev:3.50.1
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cmd=${1:-}

build_image() {
  docker build -f "$ROOT/docker/Dockerfile" \
    --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" -t "$IMAGE" "$ROOT/docker"
}

run() {
  docker image inspect "$IMAGE" >/dev/null 2>&1 || build_image
  local tty=()
  [ -t 0 ] && tty=(-it)
  docker run --rm "${tty[@]}" -e GRADLE_OPTS="-Dorg.gradle.jvmargs=\"-Xmx3g -XX:MaxMetaspaceSize=1g\"" -v "$ROOT":/src \
    -v pl-test-prep-pub:/home/dev/.pub-cache -v pl-test-prep-gradle:/home/dev/.gradle \
    "$IMAGE" "$@"
}

case $cmd in
  image)   build_image ;;
  test)    run bash -c 'flutter pub get && flutter test' ;;
  analyze) run bash -c 'flutter pub get && flutter analyze' ;;
  linux)   run bash -c 'flutter pub get && flutter build linux --release' ;;
  appimage) run bash -c 'flutter pub get && flutter build linux --release && mkdir -p build/dist && linux/packaging/build-appimage.sh build/linux/x64/release/bundle build/dist/pl-test-prep-dev-linux-x86_64.AppImage' ;;
  apk)     run bash -c 'flutter pub get && flutter build apk --release && flutter build apk --release --split-per-abi' ;;
  shell)   run bash ;;
  *) echo "usage: $0 image|test|analyze|linux|appimage|apk|shell" >&2; exit 2 ;;
esac
