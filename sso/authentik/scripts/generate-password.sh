#!/usr/bin/env bash

set -e


show_help() {
  cat <<EOF
NAME

    generate-password.sh


DESCRIPTION

    Generate passwords for Authentik docker .env file


USAGE

    ./generate-password.sh >> ./.env


OPTIONS

    -h, --help  : Show help


EOF
exit 0
}

if [[ -n "${1}" ]]; then
  show_help
fi

if ! command -v openssl >/dev/null 2>&1; then
  printf "Cannot find 'openssl' in PATH\n"
  exit 1
fi

PG_PASS="$(openssl rand -base64 36 | tr -d '\n' || true)"
AUTHENTIK_SECRET_KEY="$(openssl rand -base64 60 | tr -d '\n' || true)"

echo "PG_PASS=${PG_PASS}"
echo "AUTHENTIK_SECRET_KEY=${AUTHENTIK_SECRET_KEY}"
