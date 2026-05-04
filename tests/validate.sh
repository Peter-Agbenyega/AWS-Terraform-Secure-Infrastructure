#!/usr/bin/env bash
# validate.sh — Terraform format and validation checks
#
# Runs:
#   1. terraform fmt -check -recursive (root)
#   2. terraform init -backend=false && terraform validate (root)
#   3. terraform init -backend=false && terraform validate (each module)
#
# Exit codes:
#   0 — all checks passed
#   1 — one or more checks failed
#
# Usage: ./tests/validate.sh
#        Run from the repository root.

set -euo pipefail

# ---------------------------------------------------------------------------
# Resolve the repository root (the directory containing this script's parent)
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MODULES_DIR="${REPO_ROOT}/modules"

# ---------------------------------------------------------------------------
# Colour helpers
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Colour

PASS="${GREEN}PASS${NC}"
FAIL="${RED}FAIL${NC}"

ERRORS=0

log_info()  { echo -e "[INFO]  $*"; }
log_ok()    { echo -e "[${PASS}]  $*"; }
log_fail()  { echo -e "[${FAIL}]  $*" >&2; ERRORS=$((ERRORS + 1)); }
log_warn()  { echo -e "[${YELLOW}WARN${NC}]  $*"; }

# ---------------------------------------------------------------------------
# Check required tools
# ---------------------------------------------------------------------------
if ! command -v terraform &>/dev/null; then
  echo -e "${RED}ERROR:${NC} 'terraform' not found in PATH. Install Terraform >= 1.6.0." >&2
  exit 1
fi

TERRAFORM_VERSION=$(terraform version -json 2>/dev/null | grep -o '"terraform_version":"[^"]*"' | cut -d'"' -f4 || terraform version | head -1)
log_info "Using Terraform: ${TERRAFORM_VERSION}"
log_info "Repository root: ${REPO_ROOT}"
echo ""

# ---------------------------------------------------------------------------
# Step 1: Terraform fmt check (recursive from repo root)
# ---------------------------------------------------------------------------
log_info "Step 1/3 — Running: terraform fmt -check -recursive"
if terraform -chdir="${REPO_ROOT}" fmt -check -recursive; then
  log_ok "terraform fmt: all files are correctly formatted"
else
  log_fail "terraform fmt: formatting issues found. Run 'terraform fmt -recursive' to fix."
fi
echo ""

# ---------------------------------------------------------------------------
# Step 2: Validate the root module
# ---------------------------------------------------------------------------
log_info "Step 2/3 — Validating root module: ${REPO_ROOT}"

# Create a temporary directory for the local backend override so we don't
# pollute the working directory with a real .terraform directory.
TMP_ROOT=$(mktemp -d)
trap 'rm -rf "${TMP_ROOT}"' EXIT

# Copy root module files (excluding .terraform, .git, tests) to temp dir
rsync -a \
  --exclude='.terraform' \
  --exclude='.git' \
  --exclude='tests' \
  --exclude='*.tfstate*' \
  --exclude='backend.tf' \
  "${REPO_ROOT}/" "${TMP_ROOT}/" 2>/dev/null || {
    # rsync may not be available; fall back to running in-place
    TMP_ROOT="${REPO_ROOT}"
    trap - EXIT
  }

if terraform -chdir="${TMP_ROOT}" init -backend=false -input=false -no-color &>/dev/null; then
  if terraform -chdir="${TMP_ROOT}" validate -no-color; then
    log_ok "Root module validation passed"
  else
    log_fail "Root module validation failed"
  fi
else
  log_fail "Root module: terraform init -backend=false failed"
fi
echo ""

# ---------------------------------------------------------------------------
# Step 3: Validate each module
# ---------------------------------------------------------------------------
log_info "Step 3/3 — Validating modules in: ${MODULES_DIR}"

if [[ ! -d "${MODULES_DIR}" ]]; then
  log_warn "No modules/ directory found at ${MODULES_DIR}. Skipping module validation."
else
  MODULE_COUNT=0
  MODULE_ERRORS=0

  for module_dir in "${MODULES_DIR}"/*/; do
    if [[ ! -d "${module_dir}" ]]; then
      continue
    fi

    module_name="$(basename "${module_dir}")"
    MODULE_COUNT=$((MODULE_COUNT + 1))

    log_info "  Validating module: modules/${module_name}"

    if terraform -chdir="${module_dir}" init -backend=false -input=false -no-color &>/dev/null; then
      if terraform -chdir="${module_dir}" validate -no-color; then
        log_ok "  modules/${module_name}: validation passed"
      else
        log_fail "  modules/${module_name}: validation failed"
        MODULE_ERRORS=$((MODULE_ERRORS + 1))
      fi
    else
      log_fail "  modules/${module_name}: terraform init -backend=false failed"
      MODULE_ERRORS=$((MODULE_ERRORS + 1))
    fi
  done

  echo ""
  log_info "Module summary: ${MODULE_COUNT} modules checked, ${MODULE_ERRORS} failed"
fi

# ---------------------------------------------------------------------------
# Final summary
# ---------------------------------------------------------------------------
echo ""
echo "========================================="
if [[ "${ERRORS}" -eq 0 ]]; then
  echo -e "  ${GREEN}All checks passed.${NC}"
  echo "========================================="
  exit 0
else
  echo -e "  ${RED}${ERRORS} check(s) failed.${NC} See output above for details."
  echo "========================================="
  exit 1
fi
