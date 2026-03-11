#!/bin/bash
set -euo pipefail

# ==============================================================================
# MODULE: LOGGING
# ==============================================================================

log::error() {
  echo "[ERROR] $*" >&2
  return 0
}

log::warn() {
  echo "[WARN] $*" >&2
  return 0
}

log::info() {
  echo "[INFO] $*" >&2
  return 0
}

log::debug() {
  [[ "${LOG_LEVEL:-INFO}" == "DEBUG" ]] && echo "[DEBUG] $*" >&2
  return 0
}

# ==============================================================================
# MODULE: VALIDATION
# ==============================================================================

validation::check_count_args() {
  local error="script takes 2 args (files) <TEMPLATE> <INPUT>"

  if [[ "${#}" -eq 0 ]]; then
    error="${error} provide the args"
    log::error "$error"
    return 1
  elif [[ "${#}" -ne 2 ]]; then
    error="${error} targs:"

    for arg in "$@"; do
      error="${error} ${arg}"
    done
    log::error "$error"
    return 1
  fi

  return 0
}

validation::is_readable() {
  local target="$1"

  if [[ ! -e "$target" ]]; then
    log::error "${target} does not exist."
    return 1
  elif [[ ! -f "$target" ]]; then
    log::error "${target} is not a file."
    return 1
  elif [[ ! -r "$target" ]]; then
    log::error "${target} has no read access."
    return 1
  fi

  return 0
}

validation::check_args() {
  local counter_error=0

  if ! validation::check_count_args "$@"; then
    return 1
  fi

  if ! validation::is_readable "$1"; then
    ((++counter_error))
  fi

  if ! validation::is_readable "$2"; then
    ((++counter_error))
  fi

  if ((counter_error > 0)); then
    return 1
  fi

  return 0
}

# ==============================================================================
# MODULE: VARIABLE HANDLER
# ==============================================================================

variable_handler::find_unknown_vars() {
  local file_var_ref="$1"
  local -n vars_name_ref="$2"

  while IFS= read -r name; do
    if [[ -n "$name" ]]; then
      # local count=$(grep -o "\${$name}" "$file_var_ref" 2>/dev/null | wc -l)
      vars_name_ref+=("$name")
    fi
  done < <(grep -oP '\$\{\K[^}]+' "$file_var_ref" 2>/dev/null | sort -u) || true

  return 0
}

variable_handler::check_var_values() {
  local -n vars_names_ref="$1"
  local -n vars_values_ref="$2"
  local template_file="$3"

  for name in "${vars_names_ref[@]}"; do
    if [[ ! -v vars_values_ref["$name"] ]]; then
      log::warn "${name} variable is missing from the ${template_file} file."
    fi
  done

  return 0
}

variable_handler::find_value_vars() {
  local file_var_ref="$1"
  local -n vars_name_ref="$2"
  local -n vars_value_ref="$3"

  local pattern=$(
    IFS=\|
    echo "${vars_name_ref[*]}"
  )

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue

    local key="${line%%=*}"
    local value="${line#*=}"

    if [[ ! "$key" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
      log::warn "Invalid key '$key' at line $line_num"
    fi

    if [[ ! -v vars_value_ref["$key"] ]]; then
      vars_value_ref["$key"]="$value"
      # echo "${key}: ${value}"
    fi
  done < <(grep -E "$pattern" "$file_var_ref")

  variable_handler::check_var_values vars_name_ref vars_value_ref "$file_var_ref"

  return 0
}

variable_handler::write_vars() {
  local template_file="$1"
  local -n vars_ref="$2"

  while IFS= read -r line || [[ -n "$line" ]]; do
    for key in "${!vars_ref[@]}"; do
      local value="${vars_ref[$key]}"
      value="${value//\\/\\\\}"
      line="${line//\$\{$key\}/$value}"
    done
    printf '%s\n' "$line"
  done <"$template_file"

  return 0
}

# ==============================================================================
# MAIN ENTRY POINT
# ==============================================================================

main() {
  if ! validation::check_args "$@"; then
    exit 1
  fi

  local -a vars_names
  local -A vars_value

  if ! variable_handler::find_unknown_vars "$1" vars_names; then
    exit 1
  else
    declare -r vars_names
  fi

  if ! variable_handler::find_value_vars "$2" vars_names vars_value; then
    exit 1
  else
    declare -r vars_value
  fi

  if ! variable_handler::write_vars "$1" vars_value; then
    exit 1
  fi

  exit 0
}

main "$@"
