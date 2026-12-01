#!/usr/bin/env bash
set -euo pipefail

temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
curl --fail --location --silent --show-error --retry 2 'https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.5.1%2B2/OpenJDK25U-jdk_x64_linux_hotspot_25.0.5.1_2.tar.gz' --output "$temp/temurin.tar.gz"
printf '%s  %s\n' '760f91b22c3efc9bd1b64ff950598231be82928cc807e30691a0e7a2995a62c0' "$temp/temurin.tar.gz" | sha256sum --check
mkdir -p .jitpack-jdk
tar -xzf "$temp/temurin.tar.gz" -C .jitpack-jdk --strip-components=1
