#!/bin/bash

set -euo pipefail

# ------------------------------------------------------------------------------
# Argument Validate
# ------------------------------------------------------------------------------

check_count_args() {
  local args=("$@")
  local error="ERROR: script takes 3 args (files) [TEMPLATE] [INPUT] [OUTPUT]\n\targs:"

  if [[ "${#args[@]}" -ne 3 ]]; then
    for arg in "${args[@]}"; do
      error="${error} ${arg}"
    done
    echo -e "$error" >&2
    return 1
  fi

  return 0
}

is_readable() {
  local target="$1"

  if [[ ! -e "$target" ]]; then
    echo "ERROR: ${target} does not exist." >&2
    return 1
  elif [[ ! -f "$target" ]]; then
    echo "ERROR: ${target} is not a file." >&2
    return 1
  elif [[ ! -r "$target" ]]; then
    echo "ERROR: ${target} has no read access." >&2
    return 1
  fi

  return 0
}

is_writable() {
  local target="$1"
  local dir=$(dirname "$target")

  if [[ -e "$target" ]]; then
    if [[ ! -f "$target" ]]; then
      echo "ERROR: ${target} is not a file." >&2
      return 1
    elif [[ ! -w "$target" ]]; then
      echo "ERROR: ${target} has no write access." >&2
      return 1
    fi
  fi

  if [[ ! -d "$dir" ]]; then
    echo "ERROR: Directory '$dir' does not exist." >&2
    return 1
  fi

  if [[ ! -w "$dir" ]]; then
    echo "ERROR: No write permission in directory '$dir'." >&2
    return 1
  fi

  return 0
}

check_args() {
  local args=("$@")
  local counter_error=0

  if ! check_count_args "${args[@]}"; then
    return 1
  fi

  if ! is_readable "$1"; then
    ((++counter_error))
  fi

  if ! is_readable "$2"; then
    ((++counter_error))
  fi

  if ! is_writable "$3"; then
    ((++counter_error))
  fi

  if ((counter_error > 0)); then
    return 1
  fi

  return 0
}

load_env_template() {

}

# ------------------------------------------------------------------------------
# Main Execution
# ------------------------------------------------------------------------------

main() {
  if ! check_args "$@"; then
    exit 1
  fi

  echo "All checks passed."
}

main "$@"
