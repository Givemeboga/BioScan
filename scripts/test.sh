#!/usr/bin/env bash
# TEMPORAIRE : à remplacer par le script de M2
set -euo pipefail

venv_activate="backend/.venv/bin/activate"
if [[ ! -f "$venv_activate" ]]; then
  echo "ERREUR : venv backend/.venv introuvable. Exécuter le Build backend avant ce script." >&2
  exit 1
fi
source "$venv_activate"

if ! command -v pytest >/dev/null 2>&1; then
  echo "ERREUR : pytest est absent de backend/.venv ; vérifier backend/requirements-dev.txt." >&2
  exit 1
fi

mkdir -p reports

if pytest backend/ \
  --ignore=backend/scripts/test_db_connection.py \
  --ignore=backend/scripts/test_admin_model.py \
  --junitxml=reports/junit-backend.xml; then
  exit 0
else
  pytest_status=$?
  if [[ "$pytest_status" -eq 5 ]]; then
    echo "AUCUN TEST COLLECTÉ"
    exit 0
  fi
  exit "$pytest_status"
fi
