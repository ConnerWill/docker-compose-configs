#!/usr/bin/env bash

set -e

container_name="ollama"
models=(
  qwen3.5:9b
  gemma4:12b
)

for model in "${models[@]}"; do
  printf "\x1B[0;38;5;226mPulling model:\x1B[0;38;5;201m %s\x1B[0m\n" "${model}"
  docker exec "${container_name}" ollama pull "${model}"
done

printf "\x1B[0;38;5;46mAll models pulled successfully!\x1B[0m\n"
