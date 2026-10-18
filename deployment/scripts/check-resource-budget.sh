#!/usr/bin/env bash
# check-resource-budget.sh — audit CPU/RAM limits of a docker compose project (task A2.5, ADR proposal 0023).
#
# Fails when:
#   - a service has no deploy.resources.limits.memory or .cpus
#   - memswap_limit is missing or differs from limits.memory (containers must never swap)
#   - a single service asks for more than --max-cpus CPUs
#   - the sum of limits.memory × deploy.replicas exceeds --percent of --host-mib (default 75 % of 12 288 MiB, VPS 6)
#     (a `docker rollout` briefly doubles the replicas of the service it deploys: keep headroom)
#
# Usage (from deployment/):
#   ./scripts/check-resource-budget.sh [--host-mib 12288] [--percent 75] [--max-cpus 4] [--reserved-mib 0] -- [compose args]
#   ./scripts/check-resource-budget.sh -- --profile all
# --reserved-mib accounts for limits of other stacks on the same host (database-stack, secure-reverse-proxy).
set -euo pipefail

HOST_MIB=12288
PERCENT=75
MAX_CPUS=4
RESERVED_MIB=0
while (( $# > 0 )); do
  case "$1" in
    --host-mib) HOST_MIB="$2"; shift 2 ;;
    --percent) PERCENT="$2"; shift 2 ;;
    --max-cpus) MAX_CPUS="$2"; shift 2 ;;
    --reserved-mib) RESERVED_MIB="$2"; shift 2 ;;
    --) shift; break ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

command -v jq > /dev/null || { echo "jq is required" >&2; exit 2; }
config="$(docker compose "$@" config --format json)"

# Normalizes byte values that compose may emit as numbers ("1207959552") or with units ("1152M", "1g")
# shellcheck disable=SC2016 # jq program
report="$(jq -r '
  def bytes:
    if . == null then null
    elif type == "number" then .
    else (tostring | ascii_downcase | capture("^(?<n>[0-9.]+)\\s*(?<u>[kmgt]?)b?$")) as $m
      | ($m.n | tonumber) * ({"": 1, "k": 1024, "m": 1048576, "g": 1073741824, "t": 1099511627776}[$m.u])
    end;
  .services | to_entries[] |
  [ .key,
    ((.value.deploy.resources.limits.memory // null) | bytes // -1),
    ((.value.deploy.resources.limits.cpus // null) | if . == null then -1 else tostring | tonumber end),
    ((.value.memswap_limit // null) | bytes // -1),
    ((.value.deploy.replicas // 1) | tostring | tonumber)
  ] | @tsv' <<< "$config")"

budget_mib=$(( HOST_MIB * PERCENT / 100 ))
total_mib=0
errors=0
printf '%-22s %10s %6s %12s %8s\n' SERVICE MEM_MiB CPUS MEMSWAP_MiB REPLICAS
while IFS=$'\t' read -r name mem cpus memswap replicas; do
  mem_mib=$(( ${mem%.*} >= 0 ? ${mem%.*} / 1048576 : -1 ))
  swap_mib=$(( ${memswap%.*} >= 0 ? ${memswap%.*} / 1048576 : -1 ))
  printf '%-22s %10s %6s %12s %8s\n' "$name" "$mem_mib" "$cpus" "$swap_mib" "$replicas"
  if (( mem_mib < 0 )); then
    echo "::error::${name}: missing deploy.resources.limits.memory"; errors=$(( errors + 1 )); continue
  fi
  if [[ "$cpus" == "-1" ]]; then
    echo "::error::${name}: missing deploy.resources.limits.cpus"; errors=$(( errors + 1 ))
  elif awk -v c="$cpus" -v m="$MAX_CPUS" 'BEGIN { exit !(c > m) }'; then
    echo "::error::${name}: cpus ${cpus} > max ${MAX_CPUS}"; errors=$(( errors + 1 ))
  fi
  if (( swap_mib != mem_mib )); then
    echo "::error::${name}: memswap_limit (${swap_mib} MiB) must equal limits.memory (${mem_mib} MiB)"; errors=$(( errors + 1 ))
  fi
  total_mib=$(( total_mib + mem_mib * replicas ))
done <<< "$report"

grand_total=$(( total_mib + RESERVED_MIB ))
echo "---"
echo "Sum of limits.memory × replicas: ${total_mib} MiB (+ reserved ${RESERVED_MIB} MiB) = ${grand_total} MiB;" \
     "budget ${budget_mib} MiB (${PERCENT}% of ${HOST_MIB} MiB)"
if (( grand_total > budget_mib )); then
  echo "::error::memory budget exceeded: ${grand_total} MiB > ${budget_mib} MiB"; errors=$(( errors + 1 ))
fi
(( errors == 0 )) || { echo "${errors} problem(s) found"; exit 1; }
echo "OK"
