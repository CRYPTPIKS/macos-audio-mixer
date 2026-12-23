#!/bin/bash
# Cetak catatan rilis buat versi sekarang dari CHANGELOG.md; gagal kalau belum ditulis.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSI=$(sed -n 's/.*version = "\(.*\)".*/\1/p' Sources/MixerCore/AppInfo.swift)
CATATAN=$(awk -v judul="## $VERSI" '$0 == judul { isi = 1; next } /^## / { isi = 0 } isi && NF' CHANGELOG.md)
if [ -z "$CATATAN" ]; then
  echo "CHANGELOG.md belum punya bagian '## $VERSI'" >&2
  exit 1
fi
echo "$CATATAN"
