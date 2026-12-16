#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Host-only regression inputs, pinned to public P3i source/packaging revisions.
set -euo pipefail
root="${RUNNER_TEMP:?}/p3i-fixtures"
mkdir -p "$root"
ce=9ac15ec204103d5db13a33bbf6ad91706c284e64
kernel=0570152260891159493e5445b656679d20a645fc
work=$(mktemp -d "$RUNNER_TEMP/p3i-input.XXXXXX")
trap 'rm -rf "$work"' EXIT
download() {
  curl --fail --location --retry 3 --max-time 180 "$1" -o "$2"
}
archive() {
  download "$1" "$2"
  printf '%s  %s\n' "$3" "$2" | sha256sum --check
}
patch_ce() {
  local component="$1" source="$2"
  shift 2
  local name file
  for name in "$@"; do
    file="$work/$(basename "$name")"
    download "https://raw.githubusercontent.com/pannal/CoreELEC/$ce/packages/multimedia/$component/patches/$name" "$file"
    patch --batch --forward -p1 -d "$source" < "$file"
  done
}
case "${1:?select a fixture}" in
  kernel)
    files=(
      drivers/amlogic/media/video_processor/video_dev/amlvideo.c
      drivers/amlogic/media/video_sink/video.c
      drivers/amlogic/media/enhancement/amdolby_vision/amdolby_vision.c
      drivers/amlogic/media/enhancement/amvecm/amcsc.c
      drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/hdmi_tx_hdr10_limits.c
      drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/hw/hdmi_tx_hw.c
      drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/hw/hdmi_tx_reg.h
      drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/Makefile
      include/linux/amlogic/media/vout/hdmi_tx/hdmi_tx_module.h
      include/linux/amlogic/media/vout/hdmi_tx/hdmi_common.h
    )
    for path in "${files[@]}"; do
      mkdir -p "$work/kernel/$(dirname "$path")"
      download "https://raw.githubusercontent.com/pannal/linux-amlogic/$kernel/$path" "$work/kernel/$path"
    done
    mv "$work/kernel" "$root/kernel"
    printf '%s\n' "$kernel" > "$root/kernel.revision"
    ;;
  ffmpeg)
    # The AVI regression extracts functions from CE's packaged source. This
    # source fixture is separate from the already-pinned host FFmpeg libraries.
    archive https://ffmpeg.org/releases/ffmpeg-8.1.3.tar.xz "$work/ffmpeg.tar.xz" 7138d28c96d9d3e3af4ee3d8cad72741f8ffb40da90c1112235dea3ecd3178a3
    tar -xf "$work/ffmpeg.tar.xz" -C "$work"
    source="$work/ffmpeg-8.1.3"
    patch_ce ffmpeg "$source" \
      0001-added_upstream_mvc_patches.patch \
      0002-MKV-added-basic-block-addition-mapping-support-for-m.patch \
      0003-Add-hdr10p-raw.patch \
      0004-mlpdec-fix-crash-on-invalid-TrueHD-blocksize-with-ARM-DSP.patch \
      0005-fix_for_some_dtsx_streams_being_detected_as_dtsx_imax.patch \
      0006-avformat-matroskadec-add-support-for-selecting-Matro.patch \
      0007-add-ac4-decoder-parser-from-librempeg.patch \
      0008-recognise_the_remaining_dtsx_extension_syncwords.patch \
      0009-detect_auro3d_carried_in_dtshd_ma.patch \
      0010-detect_dtsx_carried_in_dtshd_hra.patch \
      postproc/ffmpeg-001-postproc.patch \
      libreelec/ffmpeg-001-libreelec.patch \
      libreelec/ffmpeg-003-pgs-bt2020-colorspace.patch
    mkdir -p "$root/ffmpeg-source/libavformat"
    cp "$source/libavformat/"{seek.c,avidec.c} "$root/ffmpeg-source/libavformat/"
    ;;
  bluray)
    archive https://download.videolan.org/pub/videolan/libbluray/1.5.0/libbluray-1.5.0.tar.xz "$work/bluray.tar.xz" f676408e91a5d321abf8b8d4dfdae36205c297dab5c54c3ec519639025f474a2
    tar -xf "$work/bluray.tar.xz" -C "$work"
    source="$work/libbluray-1.5.0"
    # These are the patches changing the public bluray.h; the test uses only
    # the headers, not a linked Blu-ray implementation.
    patch_ce libbluray "$source" all-001-forward-1.0.2.patch all-002-add-3D-subtitle-depth-plane-info.patch
    mkdir -p "$root/bluray/include/libbluray"
    cp "$source/src/libbluray/bluray.h" "$source/src/libbluray/decoders/overlay.h" "$root/bluray/include/libbluray/"
    ;;
  schema)
    cmake -S "$GITHUB_WORKSPACE/tools/depends/native/JsonSchemaBuilder/src" -B "$work/schema" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$work/schema" --parallel 4
    mkdir -p "$root/bin"
    cp "$work/schema/JsonSchemaBuilder" "$root/bin/"
    ;;
  fmt)
    archive https://github.com/fmtlib/fmt/archive/10.2.1.tar.gz "$work/fmt.tar.gz" 1250e4cc58bf06ee631567523f48848dc4596133e163f02615c97f78bab6c811
    tar -xf "$work/fmt.tar.gz" -C "$work"
    mkdir -p "$root/fmt"
    cp -a "$work/fmt-10.2.1/include" "$root/fmt/"
    ;;
  plexmod)
    # The existing test expects two exact revisions and a sibling Git repository.
    git init -q "$work/script.plexmod"
    git -C "$work/script.plexmod" remote add origin https://github.com/pannal/plex-for-kodi.git
    for revision in 9d4076c7e07cefa2bb1d1979860f1f975a871ac7 39245fd4a318da7c691adec0e9641060429794a6; do
      git -C "$work/script.plexmod" fetch --no-tags --depth=1 origin "$revision"
      git -C "$work/script.plexmod" update-ref "refs/heads/fixture-${revision:0:8}" FETCH_HEAD
    done
    git -C "$work/script.plexmod" show 9d4076c7:lib/player.py > /dev/null
    git -C "$work/script.plexmod" show 39245fd4:lib/player.py > /dev/null
    git -C "$work/script.plexmod" show 39245fd4:lib/windows/seekdialog.py > /dev/null
    mv "$work/script.plexmod" "$root/"
    ;;
  *) echo "Unknown fixture: $1" >&2; exit 2 ;;
esac
