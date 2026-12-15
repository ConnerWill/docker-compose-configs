#!/usr/bin/env bash
#
# Pull models into the running ollama container.
#
# Usage:
#   ./pull-models.sh [options] [model ...]
#
# Models are chosen in this order:
#   1. Models given as arguments
#   2. Models listed in the file given with --file (one per line, # comments allowed)
#   3. The default list below
#
# Environment:
#   OLLAMA_CONTAINER   Container name (default: ollama)

set -euo pipefail

container_name="${OLLAMA_CONTAINER:-ollama}"
default_models=(
  qwen3.5:9b
  gemma4:12b
)

retries=2
force=false
models_file=""
models=()

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  COLOR_RED=$'\x1B[38;5;196m'
  COLOR_YELLOW=$'\x1B[38;5;226m'
  COLOR_GREEN=$'\x1B[38;5;46m'
  COLOR_MAGENTA=$'\x1B[38;5;201m'
  COLOR_RESET=$'\x1B[0m'
else
  COLOR_RED='' COLOR_YELLOW='' COLOR_GREEN='' COLOR_MAGENTA='' COLOR_RESET=''
fi

usage() {
  cat <<EOF
Usage: ${0##*/} [options] [model ...]

Options:
  -c, --container NAME   Container name (default: ${container_name})
  -f, --file FILE        Read models from FILE (one per line, '#' comments)
  -r, --retries N        Retries per model after a failed pull (default: ${retries})
      --force            Pull even if the model is already installed
  -l, --list             List installed models and exit
  -h, --help             Show this help

With no models given, pulls: ${default_models[*]}
EOF
}

info() { printf '%s%s%s\n' "${COLOR_YELLOW}" "$*" "${COLOR_RESET}"; }
ok() { printf '%s%s%s\n' "${COLOR_GREEN}" "$*" "${COLOR_RESET}"; }
err() { printf '%s%s%s\n' "${COLOR_RED}" "$*" "${COLOR_RESET}" >&2; }

while (($#)); do
  case "$1" in
    -c | --container) container_name="${2:?--container needs a value}"; shift 2 ;;
    -f | --file) models_file="${2:?--file needs a value}"; shift 2 ;;
    -r | --retries) retries="${2:?--retries needs a value}"; shift 2 ;;
    --force) force=true; shift ;;
    -l | --list) list_only=true; shift ;;
    -h | --help) usage; exit 0 ;;
    --) shift; models+=("$@"); break ;;
    -*) err "Unknown option: $1"; usage >&2; exit 2 ;;
    *) models+=("$1"); shift ;;
  esac
done

if ! [[ "${retries}" =~ ^[0-9]+$ ]]; then
  err "--retries must be a non-negative integer"
  exit 2
fi

# Preflight checks
if ! command -v docker >/dev/null 2>&1; then
  err "docker is not installed or not in PATH"
  exit 1
fi

if [[ "$(docker inspect -f '{{.State.Running}}' "${container_name}" 2>/dev/null || true)" != "true" ]]; then
  err "Container '${container_name}' is not running. Start it with: docker compose up -d"
  exit 1
fi

if [[ "${list_only:-false}" == true ]]; then
  docker exec "${container_name}" ollama list
  exit 0
fi

# Resolve model list
if ((${#models[@]} == 0)) && [[ -n "${models_file}" ]]; then
  if [[ ! -r "${models_file}" ]]; then
    err "Cannot read models file: ${models_file}"
    exit 1
  fi
  while IFS= read -r line; do
    line="${line%%#*}"
    line="${line//[[:space:]]/}"
    [[ -n "${line}" ]] && models+=("${line}")
  done <"${models_file}"
fi

if ((${#models[@]} == 0)); then
  models=("${default_models[@]}")
fi

# Installed models, one name per line (header row skipped)
installed="$(docker exec "${container_name}" ollama list | awk 'NR > 1 {print $1}')"

is_installed() {
  local name="$1"
  # A bare name such as "mistral" resolves to "mistral:latest"
  [[ "${name}" != *:* ]] && name="${name}:latest"
  grep -Fxq -- "${name}" <<<"${installed}"
}

pull_model() {
  local model="$1" attempt
  for ((attempt = 0; attempt <= retries; attempt++)); do
    if ((attempt > 0)); then
      info "Retry ${attempt}/${retries} for ${model}..."
      sleep 5
    fi
    if docker exec "${container_name}" ollama pull "${model}"; then
      return 0
    fi
  done
  return 1
}

succeeded=()
skipped=()
failed=()

for model in "${models[@]}"; do
  if [[ "${force}" == false ]] && is_installed "${model}"; then
    info "Already installed, skipping: ${COLOR_MAGENTA}${model}"
    skipped+=("${model}")
    continue
  fi

  info "Pulling model: ${COLOR_MAGENTA}${model}"
  if pull_model "${model}"; then
    succeeded+=("${model}")
  else
    err "Failed to pull: ${model}"
    failed+=("${model}")
  fi
done

printf '\nSummary\n'
printf '  Pulled:  %s %s\n' "${#succeeded[@]}" "${succeeded[*]:-}"
printf '  Skipped: %s %s\n' "${#skipped[@]}" "${skipped[*]:-}"
printf '  Failed:  %s %s\n' "${#failed[@]}" "${failed[*]:-}"

if ((${#failed[@]} > 0)); then
  err "Some models failed to pull."
  exit 1
fi

ok "All models are available!"
