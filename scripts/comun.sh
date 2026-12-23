# Configuración compartida por todos los scripts.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
mkdir -p salida

if [ -f .env ]; then set -a; . ./.env; set +a; fi

REGISTRY="${REGISTRY:-harbor.local}"
REPO="$REGISTRY/mistock/api"
VERSION="${VERSION:-1.0.0}"
IMAGEN="$REPO:$VERSION"
SYFT="anchore/syft:v1.58.0"

# Harbor local usa HTTP. Se firma con clave propia, sin publicar nada en el
# registro público de Sigstore (Rekor).
COSIGN_HTTP=(--allow-http-registry)
COSIGN_FIRMA=(--yes --key env://COSIGN_PRIVATE_KEY --signing-config cosign-signing.json)
COSIGN_VERIFICA=(--key cosign.pub --rekor-threshold=0)

cargar_clave() {
  if [ -z "${COSIGN_PRIVATE_KEY:-}" ]; then
    [ -f cosign.key ] || { echo "Falta cosign.key: ver README, paso 4" >&2; exit 1; }
    COSIGN_PRIVATE_KEY="$(cat cosign.key)"
  fi
  export COSIGN_PRIVATE_KEY COSIGN_PASSWORD="${COSIGN_PASSWORD:-}"
}

# Referencia por digest: identifica el contenido exacto, no un nombre movible.
leer_ref() { cat salida/referencia.txt; }

entrar_harbor() {
  : "${HARBOR_USER:?Falta HARBOR_USER}" "${HARBOR_PASSWORD:?Falta HARBOR_PASSWORD}"
  printf '%s' "$HARBOR_PASSWORD" | docker login "$REGISTRY" -u "$HARBOR_USER" --password-stdin
}
