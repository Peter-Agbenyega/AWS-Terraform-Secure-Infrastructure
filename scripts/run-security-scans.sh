#!/usr/bin/env bash
# run-security-scans.sh — Run Checkov and tfsec security scans via Docker
#
# Produces:
#   compliance/checkov-baseline.json
#   compliance/tfsec-baseline.json
#
# Requirements:
#   - Docker must be installed and the daemon must be running
#   - Run from the repository root
#
# Usage:
#   ./scripts/run-security-scans.sh
#   ./scripts/run-security-scans.sh --checkov-only
#   ./scripts/run-security-scans.sh --tfsec-only

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
COMPLIANCE_DIR="${REPO_ROOT}/compliance"

CHECKOV_IMAGE="bridgecrew/checkov:latest"
TFSEC_IMAGE="aquasec/tfsec:latest"

CHECKOV_OUTPUT="${COMPLIANCE_DIR}/checkov-baseline.json"
TFSEC_OUTPUT="${COMPLIANCE_DIR}/tfsec-baseline.json"

# ---------------------------------------------------------------------------
# Colour helpers
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info()  { echo -e "${CYAN}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
RUN_CHECKOV=true
RUN_TFSEC=true

for arg in "$@"; do
  case "${arg}" in
    --checkov-only) RUN_TFSEC=false ;;
    --tfsec-only)   RUN_CHECKOV=false ;;
    --help|-h)
      echo "Usage: $(basename "$0") [--checkov-only | --tfsec-only]"
      exit 0
      ;;
    *)
      log_error "Unknown argument: ${arg}"
      exit 1
      ;;
  esac
done

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------
if ! command -v docker &>/dev/null; then
  log_error "Docker is not installed or not in PATH."
  log_error "Install Docker from https://docs.docker.com/get-docker/ and ensure the daemon is running."
  exit 1
fi

if ! docker info &>/dev/null; then
  log_error "Docker daemon is not running. Start Docker and try again."
  exit 1
fi

# Ensure the compliance output directory exists
mkdir -p "${COMPLIANCE_DIR}"

log_info "Repository root : ${REPO_ROOT}"
log_info "Output directory: ${COMPLIANCE_DIR}"
echo ""

SCAN_ERRORS=0

# ---------------------------------------------------------------------------
# Checkov scan
# ---------------------------------------------------------------------------
if [[ "${RUN_CHECKOV}" == "true" ]]; then
  log_info "Running Checkov scan..."
  log_info "Image  : ${CHECKOV_IMAGE}"
  log_info "Output : ${CHECKOV_OUTPUT}"

  # Pull the image first so we can report a clear error if it fails
  if ! docker pull "${CHECKOV_IMAGE}" &>/dev/null; then
    log_warn "Failed to pull '${CHECKOV_IMAGE}'. Attempting to use cached image if available."
  fi

  # Run Checkov. We capture both stdout (JSON results) and use --output json.
  # Checkov exits non-zero when it finds failures, so we use '|| true' to
  # prevent set -e from aborting the script — we still capture the results.
  if docker run --rm \
      -v "$(pwd):/tf" \
      "${CHECKOV_IMAGE}" \
      -d /tf \
      --output json \
      --quiet \
      > "${CHECKOV_OUTPUT}" 2>/dev/null || true; then

    if [[ -s "${CHECKOV_OUTPUT}" ]]; then
      log_ok "Checkov scan complete. Results written to: ${CHECKOV_OUTPUT}"
    else
      log_warn "Checkov produced no output. The file may be empty. Check Docker connectivity."
      SCAN_ERRORS=$((SCAN_ERRORS + 1))
    fi
  else
    log_error "Checkov scan failed to run. Check Docker and image availability."
    SCAN_ERRORS=$((SCAN_ERRORS + 1))
  fi

  echo ""
fi

# ---------------------------------------------------------------------------
# tfsec scan
# ---------------------------------------------------------------------------
if [[ "${RUN_TFSEC}" == "true" ]]; then
  log_info "Running tfsec scan..."
  log_info "Image  : ${TFSEC_IMAGE}"
  log_info "Output : ${TFSEC_OUTPUT}"

  if ! docker pull "${TFSEC_IMAGE}" &>/dev/null; then
    log_warn "Failed to pull '${TFSEC_IMAGE}'. Attempting to use cached image if available."
  fi

  # tfsec also exits non-zero when issues are found; use '|| true' for the same reason.
  if docker run --rm \
      -v "$(pwd):/src" \
      "${TFSEC_IMAGE}" \
      /src \
      --format json \
      > "${TFSEC_OUTPUT}" 2>/dev/null || true; then

    if [[ -s "${TFSEC_OUTPUT}" ]]; then
      log_ok "tfsec scan complete. Results written to: ${TFSEC_OUTPUT}"
    else
      log_warn "tfsec produced no output. The file may be empty. Check Docker connectivity."
      SCAN_ERRORS=$((SCAN_ERRORS + 1))
    fi
  else
    log_error "tfsec scan failed to run. Check Docker and image availability."
    SCAN_ERRORS=$((SCAN_ERRORS + 1))
  fi

  echo ""
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo "========================================="
if [[ "${SCAN_ERRORS}" -eq 0 ]]; then
  echo -e "${GREEN}Security scans completed successfully.${NC}"
  echo ""
  echo "Baseline files:"
  [[ "${RUN_CHECKOV}" == "true" ]] && echo "  Checkov : ${CHECKOV_OUTPUT}"
  [[ "${RUN_TFSEC}"   == "true" ]] && echo "  tfsec   : ${TFSEC_OUTPUT}"
  echo ""
  echo "Next step: run './scripts/generate-compliance-report.sh' to view a summary."
else
  echo -e "${RED}${SCAN_ERRORS} scan(s) encountered errors.${NC}"
  echo "Review the output above for details."
fi
echo "========================================="

[[ "${SCAN_ERRORS}" -eq 0 ]]
