#!/bin/bash
set -euo pipefail

# ------------------------------------------------------------------------------
# Argument Validate
# ------------------------------------------------------------------------------

check_count_args() {
  local error="ERROR: script takes 3 args (files) [TEMPLATE] [INPUT] [OUTPUT]\n\targs:"

  if [[ "${#}" -ne 3 ]]; then
    for arg in "$@"; do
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
  local counter_error=0

  if ! check_count_args "$@"; then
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

find_unknown_vars() {
  local file_var="$1"
  local -n vars_ref="$2"

  while IFS= read -r key; do
    vars_ref["$key"]=1
  done < <(grep -oP '\$\{\K[^}]+' "$file_var" | sort -u)
}

find_value_vars() {
  local file_var="$1"
  local -n vars_ref="$2"

  while IFS='=' read -r name value; do
    # Проверка, есть ли переменная в ассоциативном массиве
    if [[ -n "${vars_ref["$name"]}" ]]; then
      vars_ref["$name"]="$value"
    fi
  done < <(grep '^[^#]' "$file_var")
}

write_vars() {
  local template_file_var="$1"
  local output_file_var="$2"
  local -n vars_ref="$3"

  : >"$output_file_var"

  while IFS= read -r line; do
    for key in "${!vars_ref[@]}"; do
      line=$(echo "$line" | sed "s|\${$key}|${vars_ref[$key]}|g")
    done
    echo "$line" >>"$output_file_var"
  done <"$template_file_var"
}

# ------------------------------------------------------------------------------
# Main Execution
# ------------------------------------------------------------------------------

main() {
  if ! check_args "$@"; then
    exit 1
  fi

  echo "All checks passed."

  local -A lines
  find_unknown_vars "$1" lines
  find_value_vars "$2" lines
  write_vars "$1" "$3" lines

}

main "$@"
