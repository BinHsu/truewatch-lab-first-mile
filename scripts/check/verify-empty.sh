#!/usr/bin/env bash
# After teardown: prove this lab's containers, volumes, networks and images are gone.
#   docker compose --profile datakit down --volumes --rmi all
#   scripts/check/verify-empty.sh     -> PASS/FAIL lines, then RESULT PASS|FAIL (exit 0|1)
set -uo pipefail
source "$(dirname "$0")/lib.sh"
need_docker || result "verify-empty"
inventory
result "verify-empty $(project_name)"
