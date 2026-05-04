#!/usr/bin/env bash
# generate-compliance-report.sh — Parse Checkov and tfsec JSON baselines
#                                  and print summary counts to stdout.
#
# Requirements:
#   - jq must be installed (https://stedolan.github.io/jq/)
#   - compliance/checkov-baseline.json must exist (run run-security-scans.sh first)
#   - compliance/tfsec-baseline.json must exist   (run run-security-scans.sh first)
#
# Usage:
#   ./scripts/generate-compliance-report.sh
#   ./scripts/generate-compliance-report.sh --checkov-only
#   ./scripts/generate-compliance-report.sh --tfsec-only

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
COMPLIANCE_DIR="${REPO_ROOT}/compliance"

CHECKOV_BASELINE="${COMPLIANCE_DIR}/checkov-baseline.json"
TFSEC_BASELINE="${COMPLIANCE_DIR}/tfsec-baseline.json"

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
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
REPORT_CHECKOV=true
REPORT_TFSEC=true

for arg in "$@"; do
  case "${arg}" in
    --checkov-only) REPORT_TFSEC=false ;;
    --tfsec-only)   REPORT_CHECKOV=false ;;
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
if ! command -v jq &>/dev/null; then
  log_error "'jq' is not installed. Install it with your package manager:"
  log_error "  macOS:  brew install jq"
  log_error "  Ubuntu: apt-get install -y jq"
  exit 1
fi

# ---------------------------------------------------------------------------
# Print header
# ---------------------------------------------------------------------------
echo ""
echo -e "${BOLD}============================================================${NC}"
echo -e "${BOLD}  Compliance Scan Summary Report${NC}"
echo -e "${BOLD}  Generated: $(date -u '+%Y-%m-%d %H:%M:%S UTC')${NC}"
echo -e "${BOLD}============================================================${NC}"
echo ""

REPORT_ERRORS=0

# ---------------------------------------------------------------------------
# Checkov report
# ---------------------------------------------------------------------------
parse_checkov() {
  local file="$1"

  if [[ ! -f "${file}" ]]; then
    log_error "Checkov baseline not found: ${file}"
    log_error "Run './scripts/run-security-scans.sh' to generate it."
    REPORT_ERRORS=$((REPORT_ERRORS + 1))
    return
  fi

  if [[ ! -s "${file}" ]]; then
    log_error "Checkov baseline is empty: ${file}"
    REPORT_ERRORS=$((REPORT_ERRORS + 1))
    return
  fi

  echo -e "${BOLD}--- Checkov Results ---${NC}"
  echo "File: ${file}"
  echo ""

  # Checkov JSON can be an array (when multiple check types run) or a single object.
  # Normalise by wrapping in an array if it is an object.
  local is_array
  is_array=$(jq 'if type == "array" then true else false end' "${file}")

  if [[ "${is_array}" == "true" ]]; then
    # Multiple frameworks — aggregate across all entries
    local passed failed skipped
    passed=$(jq '[.[].summary.passed // 0] | add // 0' "${file}")
    failed=$(jq '[.[].summary.failed // 0] | add // 0' "${file}")
    skipped=$(jq '[.[].summary.skipped // 0] | add // 0' "${file}")
  else
    local passed failed skipped
    passed=$(jq '.summary.passed // 0' "${file}")
    failed=$(jq '.summary.failed // 0' "${file}")
    skipped=$(jq '.summary.skipped // 0' "${file}")
  fi

  local total=$(( passed + failed + skipped ))

  printf "  %-20s %s\n" "Passed checks:" "${GREEN}${passed}${NC}"
  printf "  %-20s %s\n" "Failed checks:" "${RED}${failed}${NC}"
  printf "  %-20s %s\n" "Skipped checks:" "${YELLOW}${skipped}${NC}"
  printf "  %-20s %s\n" "Total checks:" "${total}"
  echo ""

  # Severity breakdown for failed checks
  echo "  Failed checks by severity:"
  if [[ "${is_array}" == "true" ]]; then
    jq -r '
      [.[].results.failed_checks[]? | .severity // "UNKNOWN"] |
      group_by(.) |
      map({severity: .[0], count: length}) |
      sort_by(.severity) |
      .[] |
      "  \(.severity): \(.count)"
    ' "${file}" 2>/dev/null || echo "  (unable to parse severity breakdown)"
  else
    jq -r '
      [.results.failed_checks[]? | .severity // "UNKNOWN"] |
      group_by(.) |
      map({severity: .[0], count: length}) |
      sort_by(.severity) |
      .[] |
      "  \(.severity): \(.count)"
    ' "${file}" 2>/dev/null || echo "  (unable to parse severity breakdown)"
  fi
  echo ""

  # List CRITICAL and HIGH failures
  echo "  CRITICAL and HIGH failures:"
  local critical_high_count
  if [[ "${is_array}" == "true" ]]; then
    critical_high_count=$(jq '[.[].results.failed_checks[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length' "${file}" 2>/dev/null || echo 0)
    if [[ "${critical_high_count}" -gt 0 ]]; then
      jq -r '
        [.[].results.failed_checks[]? |
          select(.severity == "CRITICAL" or .severity == "HIGH") |
          "  [\(.severity)] \(.check_id) — \(.check.name) [\(.repo_file_path // "unknown")]"
        ][] ' "${file}" 2>/dev/null | head -20
      if [[ "${critical_high_count}" -gt 20 ]]; then
        echo "  ... and $((critical_high_count - 20)) more. See ${file} for full list."
      fi
    else
      echo -e "  ${GREEN}None found.${NC}"
    fi
  else
    critical_high_count=$(jq '[.results.failed_checks[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length' "${file}" 2>/dev/null || echo 0)
    if [[ "${critical_high_count}" -gt 0 ]]; then
      jq -r '
        [.results.failed_checks[]? |
          select(.severity == "CRITICAL" or .severity == "HIGH") |
          "  [\(.severity)] \(.check_id) — \(.check.name) [\(.repo_file_path // "unknown")]"
        ][]' "${file}" 2>/dev/null | head -20
    else
      echo -e "  ${GREEN}None found.${NC}"
    fi
  fi
  echo ""
}

# ---------------------------------------------------------------------------
# tfsec report
# ---------------------------------------------------------------------------
parse_tfsec() {
  local file="$1"

  if [[ ! -f "${file}" ]]; then
    log_error "tfsec baseline not found: ${file}"
    log_error "Run './scripts/run-security-scans.sh' to generate it."
    REPORT_ERRORS=$((REPORT_ERRORS + 1))
    return
  fi

  if [[ ! -s "${file}" ]]; then
    log_error "tfsec baseline is empty: ${file}"
    REPORT_ERRORS=$((REPORT_ERRORS + 1))
    return
  fi

  echo -e "${BOLD}--- tfsec Results ---${NC}"
  echo "File: ${file}"
  echo ""

  # tfsec JSON format: { "results": [...] }
  local total_issues
  total_issues=$(jq '.results | length' "${file}" 2>/dev/null || echo 0)

  echo "  Total issues found: ${total_issues}"
  echo ""

  # Severity breakdown
  echo "  Issues by severity:"
  jq -r '
    [.results[]? | .severity // "UNKNOWN"] |
    group_by(.) |
    map({severity: .[0], count: length}) |
    sort_by(
      if .severity == "CRITICAL" then 0
      elif .severity == "HIGH" then 1
      elif .severity == "MEDIUM" then 2
      elif .severity == "LOW" then 3
      else 4 end
    ) |
    .[] |
    "  \(.severity): \(.count)"
  ' "${file}" 2>/dev/null || echo "  (unable to parse severity breakdown)"
  echo ""

  # List CRITICAL and HIGH
  echo "  CRITICAL and HIGH issues:"
  local critical_high_count
  critical_high_count=$(jq '[.results[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length' "${file}" 2>/dev/null || echo 0)

  if [[ "${critical_high_count}" -gt 0 ]]; then
    jq -r '
      [.results[]? |
        select(.severity == "CRITICAL" or .severity == "HIGH") |
        "  [\(.severity)] \(.rule_id // .long_id // "?") — \(.description) [\(.location.filename // "unknown"):\(.location.start_line // "?")]"
      ][]
    ' "${file}" 2>/dev/null | head -20
    if [[ "${critical_high_count}" -gt 20 ]]; then
      echo "  ... and $((critical_high_count - 20)) more. See ${file} for full list."
    fi
  else
    echo -e "  ${GREEN}None found.${NC}"
  fi
  echo ""

  # Passed checks (tfsec v1+ includes passed_checks)
  local passed_count
  passed_count=$(jq '(.results_count.passed // 0)' "${file}" 2>/dev/null || echo "N/A")
  if [[ "${passed_count}" != "N/A" && "${passed_count}" != "null" ]]; then
    echo "  Passed checks: ${passed_count}"
  fi
  echo ""
}

# ---------------------------------------------------------------------------
# Run the reports
# ---------------------------------------------------------------------------
[[ "${REPORT_CHECKOV}" == "true" ]] && parse_checkov "${CHECKOV_BASELINE}"
[[ "${REPORT_TFSEC}"   == "true" ]] && parse_tfsec "${TFSEC_BASELINE}"

# ---------------------------------------------------------------------------
# Acceptance criteria check
# ---------------------------------------------------------------------------
echo -e "${BOLD}--- Acceptance Criteria ---${NC}"
echo "  Policy: Zero CRITICAL issues. Zero HIGH issues without documented justification."
echo ""

CRITERIA_FAILED=0

check_critical_high() {
  local tool="$1"
  local file="$2"
  local jq_expr="$3"

  if [[ ! -f "${file}" || ! -s "${file}" ]]; then
    return
  fi

  local count
  count=$(jq "${jq_expr}" "${file}" 2>/dev/null || echo 0)

  if [[ "${count}" -gt 0 ]]; then
    echo -e "  ${RED}FAIL${NC} ${tool}: ${count} CRITICAL/HIGH issue(s) found. Review and document justifications."
    CRITERIA_FAILED=$((CRITERIA_FAILED + 1))
  else
    echo -e "  ${GREEN}PASS${NC} ${tool}: No CRITICAL or HIGH issues found."
  fi
}

if [[ "${REPORT_CHECKOV}" == "true" && -f "${CHECKOV_BASELINE}" ]]; then
  # Determine if checkov JSON is array or object
  IS_ARR=$(jq 'if type == "array" then true else false end' "${CHECKOV_BASELINE}" 2>/dev/null || echo false)
  if [[ "${IS_ARR}" == "true" ]]; then
    JQ_EXPR='[.[].results.failed_checks[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length'
  else
    JQ_EXPR='[.results.failed_checks[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length'
  fi
  check_critical_high "Checkov" "${CHECKOV_BASELINE}" "${JQ_EXPR}"
fi

if [[ "${REPORT_TFSEC}" == "true" && -f "${TFSEC_BASELINE}" ]]; then
  check_critical_high "tfsec  " "${TFSEC_BASELINE}" \
    '[.results[]? | select(.severity == "CRITICAL" or .severity == "HIGH")] | length'
fi

echo ""
echo -e "${BOLD}============================================================${NC}"
if [[ "${CRITERIA_FAILED}" -eq 0 && "${REPORT_ERRORS}" -eq 0 ]]; then
  echo -e "${GREEN}  All acceptance criteria met.${NC}"
else
  echo -e "${RED}  ${CRITERIA_FAILED} acceptance criteria failure(s). ${REPORT_ERRORS} report error(s).${NC}"
  echo "  See compliance/scan-methodology.md for escalation guidance."
fi
echo -e "${BOLD}============================================================${NC}"
echo ""

[[ "${CRITERIA_FAILED}" -eq 0 && "${REPORT_ERRORS}" -eq 0 ]]
