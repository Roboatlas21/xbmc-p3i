#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Deliberately requires a dedicated, prepared Pannal/CoreELEC build workspace.
set -euo pipefail
ce="${P3I_CORELEC_DIR:?Set P3I_CORELEC_DIR to the prepared CoreELEC build tree}"
source_ref=7d692339ada6dcc16641bb75bed1b2e84b94fd17
ce_ref=9ac15ec204103d5db13a33bbf6ad91706c284e64
kodi="$ce/sources/kodi/xbmc-local"
test -x "$ce/scripts/build"
test -d "$kodi"
# Never reset or replace a developer's checkout. Refuse to compile the wrong tree.
test "$(git -C "$ce" rev-parse HEAD)" = "$ce_ref" || {
  echo "CoreELEC must be checked out at $ce_ref" >&2; exit 1;
}
test "$(git -C "$kodi" rev-parse HEAD)" = "$source_ref" || {
  echo "Kodi must be checked out at $source_ref" >&2; exit 1;
}
git -C "$ce" diff --quiet HEAD -- || { echo "Dirty CoreELEC source tree" >&2; exit 1; }
test -z "$(git -C "$kodi" status --porcelain)" || {
  echo "Dirty Kodi source tree" >&2; exit 1;
}
# The CoreELEC toolchain supplies the patched FFmpeg, Blu-ray and AML libraries.
export PROJECT=Amlogic-ce DEVICE=Amlogic-ng ARCH=arm
cd "$ce"
./scripts/clean kodi
./scripts/build kodi
