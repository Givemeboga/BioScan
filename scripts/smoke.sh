#!/usr/bin/env bash
# =============================================================================
# scripts/smoke.sh : smoke tests après déploiement Minikube (propriétaire : M3)
# Les vérifications tournent DANS le cluster (pod curl éphémère), donc elles
# fonctionnent depuis Jenkins avec le seul KUBECONFIG. Au moins 2 vérifications
# exigées : état de santé + une fonctionnalité métier essentielle.
# Services attendus dans le namespace : bioscan-backend (8000), bioscan-frontend (80).
# =============================================================================
set -euo pipefail

NS="${K8S_NAMESPACE:-bioscan}"
FAILED=0

# check NOM URL CODE_ATTENDU [arguments curl supplémentaires...]
# Réessaie (5 fois max) uniquement si le pod éphémère ne renvoie rien ou 000
# (sortie perdue sur machine lente). Un vrai code HTTP (401, 404, 500...) est
# pris en compte immédiatement.
check() {
  local name="$1" url="$2" expected="$3"
  shift 3
  local code="" attempt pod
  for attempt in 1 2 3 4 5; do
    pod="smoke-${name}-${RANDOM}"
    code=$(kubectl -n "$NS" run "$pod" --rm -i --quiet --restart=Never \
      --pod-running-timeout=90s --image=curlimages/curl -- \
      curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$@" "$url" 2>/dev/null || echo "000")
    code="$(echo "$code" | tr -dc '0-9' | tail -c 3)"
    if [ -n "$code" ] && [ "$code" != "000" ]; then
      break
    fi
    sleep 2
  done
  if [ "$code" = "$expected" ]; then
    echo "OK    [$name] $url -> $code"
  else
    echo "ECHEC [$name] $url -> $code (attendu $expected)"
    FAILED=1
  fi
}

echo "== Smoke tests namespace $NS =="
kubectl -n "$NS" get pods

# 1. Santé du backend (endpoint /health ajouté par M4)
check backend-health http://bioscan-backend:8000/health 200

# 2. Le frontend sert l'application
check frontend-page http://bioscan-frontend/ 200

# 3. Documentation de l'API disponible
check api-docs http://bioscan-backend:8000/docs 200

# 4. Fonction métier : le backend interroge la base (mauvais mot de passe -> 401)
#    Un 500 signalerait une base injoignable.
check login-refuse http://bioscan-backend:8000/api/auth/login 401 \
  -X POST -H 'Content-Type: application/json' \
  -d '{"email":"smoke@example.com","password":"mauvais"}'

if [ "$FAILED" -ne 0 ]; then
  echo "== Smoke tests EN ECHEC =="
  exit 1
fi
echo "== Smoke tests réussis =="
