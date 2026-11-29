#!/usr/bin/env bash
# =============================================================================
# scripts/test.sh : tests unitaires + tests d'intégration (propriétaire : M2)
# Appelé par le Jenkinsfile depuis la racine du dépôt, après le stage Build.
# Produit : reports/junit-unit.xml, reports/junit-integration.xml, reports/coverage.xml
#
# Hypothèses à vérifier :
#  - tests dans backend/tests/unit et backend/tests/integration
#  - le backend lit la variable d'environnement DATABASE_URL (sinon adapter)
#  - backend/schema.sql initialise la base de test
# =============================================================================
set -euo pipefail

ROOT="$(pwd)"
mkdir -p reports
PG="pg-test-${BUILD_NUMBER:-local}"
NET="${DOCKER_NETWORK:-cicd}"

# Jenkins en conteneur : on joint la base par son nom sur le réseau Docker.
# Jenkins sur la machine : on publie un port local.
if [ -f /.dockerenv ]; then
  docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET"
  NETARGS="--network $NET"; HOST="$PG"; PORT=5432
else
  NETARGS="-p 55432:5432"; HOST="localhost"; PORT=55432
fi

cleanup() { docker rm -f "$PG" >/dev/null 2>&1 || true; }
trap cleanup EXIT
cleanup

echo ">> Démarrage de la base PostgreSQL de test ($PG)"
docker run -d --name "$PG" $NETARGS \
  -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=test -e POSTGRES_DB=bioscan_test \
  postgres:15 >/dev/null

until docker exec "$PG" pg_isready -U postgres -d bioscan_test >/dev/null 2>&1; do sleep 2; done
docker exec -i "$PG" psql -v ON_ERROR_STOP=1 -U postgres -d bioscan_test < backend/schema.sql >/dev/null

# Couverture : limitée à la logique métier testable (cible >= 60 %).
cat > reports/.coveragerc <<EOF
[run]
relative_files = True
source =
    backend/medical_engine
    backend/parsers
    backend/services
omit =
    */tests/*
    */.venv/*
EOF

VENV="$ROOT/backend/.venv/bin"
export PYTHONPATH="$ROOT/backend"
export TESTING=1

echo ">> Tests unitaires"
"$VENV/pytest" backend/tests/unit -c backend/pytest.ini \
  --junitxml=reports/junit-unit.xml \
  --cov --cov-config=reports/.coveragerc \
  --cov-report=xml:reports/coverage.xml --cov-report=term

echo ">> Tests d'intégration (base ${HOST}:${PORT})"
DATABASE_URL="postgresql://postgres:test@${HOST}:${PORT}/bioscan_test" \
"$VENV/pytest" backend/tests/integration -c backend/pytest.ini \
  --junitxml=reports/junit-integration.xml

# Frontend : tests optionnels (ne bloquent que s'il y en a et qu'ils échouent).
if grep -q '"test"' frontend/package.json 2>/dev/null; then
  echo ">> Tests frontend"
  (cd frontend && CI=true npm test -- --watchAll=false --passWithNoTests)
fi

echo ">> Tests terminés avec succès"
