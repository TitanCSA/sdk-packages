#!/usr/bin/env bash
set -euo pipefail

temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT

curl --fail --location --silent --show-error --retry 2 'https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.5.1%2B2/OpenJDK25U-jdk_x64_linux_hotspot_25.0.5.1_2.tar.gz' --output "$temp/temurin.tar.gz"
printf '%s  %s\n' '760f91b22c3efc9bd1b64ff950598231be82928cc807e30691a0e7a2995a62c0' "$temp/temurin.tar.gz" | sha256sum --check
mkdir -p .jitpack-jdk
tar -xzf "$temp/temurin.tar.gz" -C .jitpack-jdk --strip-components=1

maven='apache-maven-3.9.11-bin.tar.gz'
curl --fail --location --silent --show-error --retry 2 "https://maven-central.storage.googleapis.com/maven2/org/apache/maven/apache-maven/3.9.11/$maven" --output "$temp/$maven"
printf '%s  %s\n' 'bcfe4fe305c962ace56ac7b5fc7a08b87d5abd8b7e89027ab251069faebee516b0ded8961445d6d91ec1985dfe30f8153268843c89aa392733d1a3ec956c9978' "$temp/$maven" | sha512sum --check
mkdir -p .jitpack-maven
tar -xzf "$temp/$maven" -C .jitpack-maven --strip-components=1
