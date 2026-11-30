#!/usr/bin/env bash
# =============================================================================
# scripts/security-scan.sh : scans DevSecOps (propriétaire : M4)
# Usage : ./scripts/security-scan.sh deps | images
#
# Seuils bloquants (à justifier dans le rapport) :
#   pip-audit            toute vulnérabilité connue (pas de classement par sévérité)
#   npm audit            niveau HIGH et au-dessus (dépendances de production uniquement)
#   OWASP Dep-Check      CVSS >= 7
#   Trivy                HIGH et CRITICAL corrigeables (--ignore-unfixed)
# Exceptions : fichier .trivyignore, chaque ligne précédée d'un commentaire
# (motif, date, approbateur) et validée en pull request par un autre membre.
# =============================================================================
set -euo pipefail

MODE="${1:-}"
mkdir -p reports

# Monte le dépôt dans un conteneur Docker lancé depuis Jenkins.
# Si Jenkins est lui-même un conteneur, on réutilise ses volumes (même chemin).
docker_mount_args() {
  if [ -f /.dockerenv ]; then
    echo "--volumes-from $(hostname) -w $PWD"
  else
    echo "-v $PWD:$PWD -w $PWD"
  fi
}

TRIVY_IMAGE="aquasec/trivy:0.76.2"

run_trivy() {
  docker run --rm \
    --volume /var/run/docker.sock:/var/run/docker.sock \
    --volume trivy-cache:/root/.cache \
    $(docker_mount_args) \
    "$TRIVY_IMAGE" "$@"
}

case "$MODE" in
  deps)
    echo ">> pip-audit (backend)"
    docker run --rm $(docker_mount_args) python:3.11-slim sh -c '
      set -e
      cd backend
      . .venv/bin/activate
      pip install --quiet pip-audit
      pip-audit -r requirements.txt -f json -o ../reports/pip-audit.json
    '

    echo ">> npm audit (frontend, production, niveau HIGH)"
    (cd frontend && npm audit --omit=dev --audit-level=high | tee ../reports/npm-audit.txt)

    echo ">> OWASP Dependency-Check (backend, CVSS >= 7)"
    # La première exécution télécharge la base NVD : très long sans clé d'API.
    KEYARG=""
    if [ -n "${NVD_API_KEY:-}" ]; then KEYARG="--nvdApiKey $NVD_API_KEY"; fi
    docker run --rm -u root $(docker_mount_args) \
      -v odc-data:/usr/share/dependency-check/data \
      owasp/dependency-check:latest \
      --scan "$PWD/backend" --exclude "**/.venv/**" --enableExperimental \
      --failOnCVSS 7 --format HTML --out "$PWD/reports" $KEYARG \
      || { chmod -R a+rwX reports || true; echo "Dependency-Check : vulnérabilité >= 7 ou erreur"; exit 1; }
    chmod -R a+rwX reports || true
    ;;

  images)
    touch .trivyignore
    for IMG in "${BACKEND_IMG:?BACKEND_IMG manquant}" "${FRONTEND_IMG:?FRONTEND_IMG manquant}"; do
      NAME="$(basename "${IMG%:*}")"
      REPORT="reports/trivy-${NAME}.txt"
      rm -f "$REPORT"
      echo ">> Trivy : $IMG"
      if run_trivy image --exit-code 1 --severity HIGH,CRITICAL --ignore-unfixed \
        --ignorefile .trivyignore -o "$REPORT" "$IMG"; then
        echo "Trivy OK pour $IMG"
      else
        STATUS=$?
        if [ -s "$REPORT" ]; then cat "$REPORT"; fi
        echo "Échec de Trivy (code $STATUS) pour $IMG; voir le rapport et le message ci-dessus." >&2
        exit "$STATUS"
      fi
    done
    ;;

  *)
    echo "Usage : $0 deps|images" >&2
    exit 2
    ;;
esac
