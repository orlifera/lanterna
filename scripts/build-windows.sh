#!/usr/bin/env bash
# Builds Lanterna for Windows, on Windows, macOS or Linux. Needs the .NET 10 SDK.
#   scripts/build-windows.sh              # build/windows/Lanterna-win-x64.zip
#   scripts/build-windows.sh win-arm64
set -euo pipefail
cd "$(dirname "$0")/.."
RID="${1:-win-x64}"; OUT="build/windows/$RID/Lanterna"
rm -rf "build/windows/$RID" "build/windows/Lanterna-$RID.zip"
dotnet publish windows/src/App/Lanterna.csproj -c Release -r "$RID" --self-contained true -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -p:DebugType=none -o "$OUT" -v quiet --nologo
cd "build/windows/$RID"
if command -v zip >/dev/null; then zip -qr "../Lanterna-$RID.zip" Lanterna; else powershell -NoProfile -Command "Compress-Archive Lanterna ../Lanterna-$RID.zip"; fi
ls -l "../Lanterna-$RID.zip"
