#!/usr/bin/env bash
# =============================================================================
# scripts/test.sh : tests unitaires + tests d'intégration (propriétaire : M2)
# Appelé par le Jenkinsfile depuis la racine du dépôt, après le stage Build.
#
# Produit : reports/junit-unit.xml, reports/junit-integration.xml,
#           reports/coverage.xml (couverture cumulée unitaires + intégration)
#
# Étapes :
#   1. démarre PostgreSQL 15 dans un conteneur jetable (ou utilise une base
#      existante si USE_EXTERNAL_DB=1 et DATABASE_URL sont définis) ;
#   2. vérifie que backend/schema.sql s'exécute sur une base vierge ;
#   3. tests unitaires (sans base de données) ;
#   4. tests d'intégration (base « bioscan_test », schéma construit depuis les
#      modèles SQLAlchemy, voir backend/tests/integration/conftest.py) ;
#   5. tests frontend s'il y en a.
#
# Variables optionnelles : COV_MIN (défaut 60), SCHEMA_CHECK=0 pour ignorer
# l'étape 2, PYTHON pour choisir l'interpréteur.
# =============================================================================
set -euo pipefail

ROOT="$(pwd)"
mkdir -p reports

PYTHON="${PYTHON:-$ROOT/backend/.venv/bin/python}"
[ -x "$PYTHON" ] || PYTHON="$(command -v python3)"
COV_MIN="${COV_MIN:-60}"

export SECRET_KEY="${SECRET_KEY:-cle-de-test-uniquement}"
export TESTING=1

PG=""
cleanup() { [ -n "$PG" ] && docker rm -f "$PG" >/dev/null 2>&1 || true; }
trap cleanup EXIT

# ---------------------------------------------------------------- 1. PostgreSQL
if [ "${USE_EXTERNAL_DB:-0}" = "1" ]; then
  : "${DATABASE_URL:?DATABASE_URL est obligatoire avec USE_EXTERNAL_DB=1}"
  ADMIN_URL="${DATABASE_URL%/*}/postgres"
  psql_run() { psql -v ON_ERROR_STOP=1 "$ADMIN_URL" "$@"; }
  psql_db()  { local db="$1"; shift; psql -v ON_ERROR_STOP=1 "${DATABASE_URL%/*}/$db" "$@"; }
  echo ">> Base PostgreSQL externe : ${DATABASE_URL%%@*}@..."
else
  PG="pg-test-${BUILD_NUMBER:-local}-$$"
  NET="${DOCKER_NETWORK:-cicd}"
  # Jenkins en conteneur : on joint la base par son nom sur le réseau Docker.
  # Jenkins sur la machine : on publie un port local.
  if [ -f /.dockerenv ]; then
    docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET" >/dev/null
    NETARGS="--network $NET"; HOST="$PG"; PORT=5432
  else
    NETARGS="-p 55433:5432"; HOST="localhost"; PORT=55433
  fi
  docker rm -f "$PG" >/dev/null 2>&1 || true
  echo ">> Démarrage de PostgreSQL 15 ($PG)"
  docker run -d --name "$PG" $NETARGS \
    -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=test -e POSTGRES_DB=bioscan_test \
    postgres:15 >/dev/null
  until docker exec "$PG" pg_isready -U postgres -d bioscan_test >/dev/null 2>&1; do sleep 2; done
  sleep 2   # laisse l'initialisation de l'image se terminer
  psql_run() { docker exec -i "$PG" psql -v ON_ERROR_STOP=1 -U postgres -d postgres "$@"; }
  psql_db()  { local db="$1"; shift; docker exec -i "$PG" psql -v ON_ERROR_STOP=1 -U postgres -d "$db" "$@"; }
  export DATABASE_URL="postgresql://postgres:test@${HOST}:${PORT}/bioscan_test"
fi

# Garde-fou : les tests d'intégration vident les tables de cette base.
case "${DATABASE_URL##*/}" in
  *test*) ;;
  *) echo "ERREUR : le nom de la base doit contenir 'test' (${DATABASE_URL##*/})" >&2; exit 2 ;;
esac

# ------------------------------------------------------ 2. Validité de schema.sql
if [ "${SCHEMA_CHECK:-1}" = "1" ]; then
  echo ">> Vérification de backend/schema.sql sur une base vierge"
  psql_run -q -c "DROP DATABASE IF EXISTS bioscan_schema_check" -c "CREATE DATABASE bioscan_schema_check"
  if ! psql_db bioscan_schema_check -q < backend/schema.sql >reports/schema-check.log 2>&1; then
    echo "ERREUR : backend/schema.sql ne s'exécute pas sur une base vierge :" >&2
    tail -n 15 reports/schema-check.log >&2
    exit 3
  fi
  psql_run -q -c "DROP DATABASE IF EXISTS bioscan_schema_check"
  echo "   schema.sql OK"
fi

# --------------------------------------------------------------- Couverture
# Périmètre : logique métier testable (moteur d'analyse, parseurs, services,
# sécurité, authentification). Chemins relatifs à la racine du dépôt : ils
# correspondent à sonar.sources=backend.
cat > reports/.coveragerc <<'RC'
[run]
source = backend
relative_files = True
omit =
    */tests/*
    */.venv/*
[report]
include =
    backend/medical_engine/*
    backend/parsers/*
    backend/services/*
    backend/utils/security.py
    backend/api/routers/auth.py
RC

PYTEST=("$PYTHON" -m pytest -c backend/pytest.ini -p no:cacheprovider)

# -------------------------------------------------------- 3. Tests unitaires
echo ">> Tests unitaires"
"${PYTEST[@]}" backend/tests/unit \
  --junitxml=reports/junit-unit.xml \
  --cov --cov-config=reports/.coveragerc --cov-report=

# --------------------------------------------------- 4. Tests d'intégration
echo ">> Tests d'intégration"
"${PYTEST[@]}" backend/tests/integration \
  --junitxml=reports/junit-integration.xml \
  --cov --cov-append --cov-config=reports/.coveragerc \
  --cov-report=xml:reports/coverage.xml --cov-report=term \
  --cov-fail-under="$COV_MIN"

# ------------------------------------------------------------- 5. Frontend
if grep -q '"test"' frontend/package.json 2>/dev/null; then
  echo ">> Tests frontend"
  (cd frontend && CI=true npm test -- --watchAll=false --passWithNoTests)
fi

echo ">> Tests terminés avec succès"
