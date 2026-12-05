#!/usr/bin/env bash
set -euo pipefail

REPO="Glitch-Inn-Matrix/Typewriter"
ZIP_NAME="Typewriter-Notes-macOS.zip"
APP_NAME="Typewriter Notes.app"
INSTALL_DIR="/Applications"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading latest release of Typewriter Notes..."
curl -fsSL "https://github.com/${REPO}/releases/latest/download/${ZIP_NAME}" -o "${TMP_DIR}/${ZIP_NAME}"
curl -fsSL "https://github.com/${REPO}/releases/latest/download/${ZIP_NAME}.sha256" -o "${TMP_DIR}/${ZIP_NAME}.sha256"

echo "Verifying SHA-256 checksum..."
(cd "$TMP_DIR" && shasum -a 256 -c "${ZIP_NAME}.sha256")

echo "Extracting ${APP_NAME}..."
ditto -x -k "${TMP_DIR}/${ZIP_NAME}" "${TMP_DIR}/extracted"

if [ -d "${INSTALL_DIR}/${APP_NAME}" ]; then
  echo "Replacing existing ${INSTALL_DIR}/${APP_NAME}..."
  rm -rf "${INSTALL_DIR}/${APP_NAME}"
fi

mv "${TMP_DIR}/extracted/${APP_NAME}" "${INSTALL_DIR}/${APP_NAME}"
xattr -cr "${INSTALL_DIR}/${APP_NAME}" 2>/dev/null || true

echo "Installed to ${INSTALL_DIR}/${APP_NAME}"
open "${INSTALL_DIR}/${APP_NAME}"
