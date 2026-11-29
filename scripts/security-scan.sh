#!/usr/bin/env bash
set -euo pipefail

mode="${1:-}"
printf '%s\n' "TEMPORAIRE : à remplacer par le script de M4" >&2

case "$mode" in
  deps|images)
    printf 'Le mode "%s" n’est pas implémenté; aucun rapport n’a été généré.\n' "$mode" >&2
    exit 2
    ;;
  *)
    printf 'Usage: %s {deps|images}\n' "${0##*/}" >&2
    exit 2
    ;;
esac
