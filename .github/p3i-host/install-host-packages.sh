#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
# Direct Ubuntu archives avoid the intermittent hosted mirror used by the runner.
mkdir -p "$RUNNER_TEMP/p3i-apt"
cat > "$RUNNER_TEMP/p3i-apt/ubuntu.sources" <<'SOURCES'
Types: deb
URIs: https://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: https://archive.ubuntu.com/ubuntu/
Suites: noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
SOURCES
apt_options=(
  -o Dir::Etc::sourcelist=/dev/null
  -o "Dir::Etc::sourceparts=$RUNNER_TEMP/p3i-apt"
  -o Acquire::ForceIPv4=true
  -o Acquire::https::Timeout=30
  -o Acquire::Retries=3
)
sudo apt-get "${apt_options[@]}" -o APT::Update::Error-Mode=any update
sudo DEBIAN_FRONTEND=noninteractive apt-get "${apt_options[@]}" install -y --no-install-recommends \
  build-essential autoconf automake libtool pkg-config nasm python3 python3-numpy python3-pil ffmpeg libbluray-dev libgtest-dev python3-yaml \
  libdav1d-dev libgnutls28-dev libva-dev libvdpau-dev libdrm-dev \
  libfontconfig-dev libfreetype6-dev libfribidi-dev libharfbuzz-dev fonts-dejavu-core \
  libfmt-dev libssl-dev libasound2-dev libxml2-dev libcurl4-openssl-dev \
  libtinyxml-dev libtinyxml2-dev libpcre2-dev libegl1-mesa-dev libgles2-mesa-dev libgl1-mesa-dev \
  libcec-dev libudev-dev liblzo2-dev libsqlite3-dev zlib1g-dev libpng-dev libjpeg-dev \
  libspdlog-dev nlohmann-json3-dev rapidjson-dev
