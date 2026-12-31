#!/usr/bin/env bash
# Compile the French user manual (Typst → PDF).
# Usage (from this directory or repo root):
#   docs/user/compile-fr.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${ROOT}/../.." && pwd)"
OUT_DIR="${ROOT}/PDF"
OUT="${OUT_DIR}/Luthier-Manuel-Utilisateur.pdf"
SRC="${ROOT}/Source/Luthier-Manuel-Utilisateur.typ"
VERSION_PY="${REPO_ROOT}/app/version.py"
mkdir -p "${OUT_DIR}"

if ! command -v typst >/dev/null 2>&1; then
  echo "Error: typst is not installed. Try: brew install typst" >&2
  exit 1
fi

PRODUCT_VERSION="$(
  sed -n 's/^VERSION = "\([^"]*\)".*/\1/p' "${VERSION_PY}" | head -n1
)"
if [[ -z "${PRODUCT_VERSION}" ]]; then
  echo "Error: could not read VERSION from ${VERSION_PY}" >&2
  exit 1
fi
REVISION_DATE="$(date +%d/%m/%Y)"

typst compile \
  --root "${ROOT}" \
  --font-path "${ROOT}/Fonts" \
  --ignore-system-fonts \
  --input "product-version=${PRODUCT_VERSION}" \
  --input "revision-date=${REVISION_DATE}" \
  "${SRC}" \
  "${OUT}"

echo "Wrote ${OUT} (product ${PRODUCT_VERSION}, revision ${REVISION_DATE})"
ls -lh "${OUT}"
