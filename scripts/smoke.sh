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

check() {
  local name="$1" url="$2" expected="$3"
  local pod="smoke-${name}-${RANDOM}"
  local code
  code=$(kubectl -n "$NS" run "$pod" --rm -i --quiet --restart=Never \
    --pod-running-timeout=90s --image=curlimages/curl -- \
    curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$url" 2>/dev/null || echo "000")
  code="$(echo "$code" | tr -dc '0-9' | tail -c 3)"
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

# 3. Fonction métier essentielle : documentation de l'API disponible.
#    A REMPLACER/COMPLETER par un vrai appel métier, par exemple une connexion
#    avec un compte de démonstration (code attendu 200) ou un refus 401 sur
#    un mauvais mot de passe : adapter l'URL, la méthode et le code attendu.
check api-docs http://bioscan-backend:8000/docs 200

if [ "$FAILED" -ne 0 ]; then
  echo "== Smoke tests EN ECHEC =="
  exit 1
fi
echo "== Smoke tests réussis =="
