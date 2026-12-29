#!/usr/bin/env bash
# Writes .env with the keys of .env.example, each from the environment or as
# the example has it. Run inside app/
set -euo pipefail

while IFS= read -r line; do
  case "$line" in
    [A-Z]*=*)
      key="${line%%=*}"
      value="${!key:-}"
      printf '%s=%s\n' "$key" "${value:-${line#*=}}"
      ;;
  esac
done < .env.example > .env
