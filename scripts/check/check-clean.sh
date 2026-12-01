#!/usr/bin/env bash
# Before a run: Docker answers and nothing of this lab is left from an earlier run (containers, volumes, networks, images).
#   scripts/check/check-clean.sh      -> PASS/FAIL lines, then RESULT PASS|FAIL (exit 0|1)
set -uo pipefail
source "$(dirname "$0")/lib.sh"
need_docker || result "check-clean"
pass "docker daemon reachable ($(docker info --format '{{.ServerVersion}}'))"
inventory
result "check-clean $(project_name)"
