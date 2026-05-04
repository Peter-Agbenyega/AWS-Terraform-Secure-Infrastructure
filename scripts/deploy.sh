#!/usr/bin/env bash
# deploy.sh — Terraform init, plan, and apply with confirmation
#
# Runs:
#   1. terraform init
#   2. terraform plan -out=tfplan
#   3. Prompts for confirmation
#   4. terraform apply tfplan
#
# Options:
#   --auto-approve    Skip the interactive confirmation prompt (CI use only)
#   --plan-only       Run init and plan, then exit without applying
#   --destroy         Run terraform destroy instead of apply
#   --var-file FILE   Pass an additional var file to plan/apply
#
# Usage:
#   ./scripts/deploy.sh
#   ./scripts/deploy.sh --plan-only
#   ./scripts/deploy.sh --auto-approve
#   ./scripts/deploy.sh --var-file=envs/prod.tfvars

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PLAN_FILE="${REPO_ROOT}/tfplan"

# ---------------------------------------------------------------------------
# Colour helpers
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

log_info()  { echo -e "${CYAN}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }
log_step()  { echo ""; echo -e "${BOLD}==> $*${NC}"; }

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
AUTO_APPROVE=false
PLAN_ONLY=false
DESTROY=false
EXTRA_VAR_FILES=()

for arg in "$@"; do
  case "${arg}" in
    --auto-approve)    AUTO_APPROVE=true ;;
    --plan-only)       PLAN_ONLY=true ;;
    --destroy)         DESTROY=true ;;
    --var-file=*)      EXTRA_VAR_FILES+=("${arg#*=}") ;;
    --help|-h)
      echo "Usage: $(basename "$0") [--auto-approve] [--plan-only] [--destroy] [--var-file=FILE]"
      exit 0
      ;;
    *)
      log_error "Unknown argument: ${arg}"
      exit 1
      ;;
  esac
done

# Build extra -var-file flags
VAR_FILE_FLAGS=()
for vf in "${EXTRA_VAR_FILES[@]}"; do
  VAR_FILE_FLAGS+=("-var-file=${vf}")
done

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------
if ! command -v terraform &>/dev/null; then
  log_error "'terraform' not found in PATH. Install Terraform >= 1.6.0."
  exit 1
fi

TERRAFORM_VERSION=$(terraform version -json 2>/dev/null | grep -o '"terraform_version":"[^"]*"' | cut -d'"' -f4 || terraform version | head -1 | awk '{print $2}')
log_info "Terraform version : ${TERRAFORM_VERSION}"

if ! command -v aws &>/dev/null; then
  log_error "'aws' CLI not found in PATH. Install the AWS CLI and configure credentials."
  exit 1
fi

# Confirm AWS credentials are valid
log_info "Verifying AWS credentials..."
CALLER_IDENTITY=$(aws sts get-caller-identity --output json 2>&1) || {
  log_error "AWS credentials are invalid or expired. Run 'aws configure' or refresh your SSO token."
  exit 1
}
AWS_ACCOUNT=$(echo "${CALLER_IDENTITY}" | grep -o '"Account": *"[^"]*"' | cut -d'"' -f4)
AWS_ARN=$(echo "${CALLER_IDENTITY}"     | grep -o '"Arn": *"[^"]*"'     | cut -d'"' -f4)
log_info "AWS account       : ${AWS_ACCOUNT}"
log_info "Caller identity   : ${AWS_ARN}"

# Confirm we are in the correct directory
if [[ ! -f "${REPO_ROOT}/main.tf" ]]; then
  log_error "main.tf not found in '${REPO_ROOT}'. Run this script from the repository root."
  exit 1
fi

log_info "Working directory : ${REPO_ROOT}"

# ---------------------------------------------------------------------------
# Safety confirmation for destructive operations
# ---------------------------------------------------------------------------
if [[ "${DESTROY}" == "true" && "${AUTO_APPROVE}" == "false" ]]; then
  echo ""
  echo -e "${RED}${BOLD}WARNING: You are about to run 'terraform destroy'.${NC}"
  echo -e "${RED}This will permanently delete all managed infrastructure in account ${AWS_ACCOUNT}.${NC}"
  echo ""
  read -r -p "Type 'destroy' to confirm: " CONFIRM
  if [[ "${CONFIRM}" != "destroy" ]]; then
    log_warn "Destroy cancelled."
    exit 0
  fi
fi

# ---------------------------------------------------------------------------
# Step 1: terraform init
# ---------------------------------------------------------------------------
log_step "Step 1/3 — Initializing Terraform"
terraform -chdir="${REPO_ROOT}" init -input=false
log_ok "terraform init complete"

# ---------------------------------------------------------------------------
# Step 2: terraform plan
# ---------------------------------------------------------------------------
if [[ "${DESTROY}" == "true" ]]; then
  log_step "Step 2/3 — Planning DESTROY"
  terraform -chdir="${REPO_ROOT}" plan \
    -destroy \
    -out="${PLAN_FILE}" \
    -input=false \
    "${VAR_FILE_FLAGS[@]+"${VAR_FILE_FLAGS[@]}"}"
else
  log_step "Step 2/3 — Planning deployment"
  terraform -chdir="${REPO_ROOT}" plan \
    -out="${PLAN_FILE}" \
    -input=false \
    "${VAR_FILE_FLAGS[@]+"${VAR_FILE_FLAGS[@]}"}"
fi

log_ok "terraform plan complete. Plan saved to: ${PLAN_FILE}"

if [[ "${PLAN_ONLY}" == "true" ]]; then
  echo ""
  log_info "--plan-only flag set. Exiting without applying."
  exit 0
fi

# ---------------------------------------------------------------------------
# Step 3: Confirmation prompt
# ---------------------------------------------------------------------------
if [[ "${AUTO_APPROVE}" == "false" ]]; then
  echo ""
  echo -e "${YELLOW}Review the plan above before continuing.${NC}"
  echo ""
  read -r -p "Apply the above plan? (yes/no): " CONFIRM
  if [[ "${CONFIRM}" != "yes" ]]; then
    log_warn "Apply cancelled. The plan file has been retained at: ${PLAN_FILE}"
    exit 0
  fi
fi

# ---------------------------------------------------------------------------
# Step 4: terraform apply
# ---------------------------------------------------------------------------
log_step "Step 3/3 — Applying plan"
terraform -chdir="${REPO_ROOT}" apply "${PLAN_FILE}"

# Clean up the saved plan file
rm -f "${PLAN_FILE}"

# ---------------------------------------------------------------------------
# Post-apply summary
# ---------------------------------------------------------------------------
echo ""
echo -e "${BOLD}============================================================${NC}"
if [[ "${DESTROY}" == "true" ]]; then
  echo -e "${GREEN}  Destroy complete.${NC}"
else
  echo -e "${GREEN}  Deployment complete.${NC}"
  echo ""
  echo "  Key outputs:"
  terraform -chdir="${REPO_ROOT}" output 2>/dev/null || true
  echo ""
  echo "  Next step: run the post-deployment verification checklist in docs/deployment-guide.md"
fi
echo -e "${BOLD}============================================================${NC}"
