#!/usr/bin/env bash
# Run every lesson example against the emulator selected by the sourced profile (ADR-0005).
# In each examples/ folder: setup-*.sh first, then the other scripts in name order, then cleanup*.sh.
# A script that fails fails the job.
set -euo pipefail
status=0
while IFS= read -r dir; do
  mapfile -t ordered < <(
    find "$dir" -maxdepth 1 -name 'setup-*.sh' | sort
    find "$dir" -maxdepth 1 \( -name '*.sh' -o -name '*.py' \) ! -name 'setup-*' ! -name 'cleanup*' | sort
    find "$dir" -maxdepth 1 -name 'cleanup*.sh' | sort
  )
  for script in "${ordered[@]}"; do
    echo "::group::$script"
    case "$script" in
      *.sh) bash "$script" || { echo "::error file=$script::example failed"; status=1; } ;;
      *.py) python3 "$script" || { echo "::error file=$script::example failed"; status=1; } ;;
    esac
    echo "::endgroup::"
  done
done < <(find . -path ./.git -prune -o -type d -name examples -path './[0-9][0-9]-*' -print | sort)
exit "$status"
