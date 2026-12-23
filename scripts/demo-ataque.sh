#!/usr/bin/env bash
# Demo: tres intentos de engaño que tienen que fallar.
# Requiere una versión ya publicada y firmada.
. "$(dirname "$0")/comun.sh"
# Tag nuevo en cada corrida: Harbor también bloquea volver a usar uno sin firma.
PIRATA="$REPO:pirata-$(date +%s)"
LOG=salida/demo.log
REF="$(leer_ref)"
entrar_harbor >/dev/null 2>&1 || { echo "No se pudo entrar a Harbor" >&2; exit 1; }

echo "1) Subir una imagen alterada, sin firma, e intentar descargarla"
printf 'FROM %s\nLABEL alterada=si\n' "$IMAGEN" |
  docker buildx build --provenance=false --load -t "$PIRATA" - >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
docker push "$PIRATA" >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
docker image rm "$PIRATA" >/dev/null
if docker pull "$PIRATA" >"$LOG" 2>&1; then
  echo "   MAL: Harbor permitió la descarga"; exit 1
fi
grep -q 412 "$LOG" || { echo "   Falló por otro motivo:"; cat "$LOG"; exit 1; }
echo "   BLOQUEADA por Harbor (412 Precondition Failed)"

echo "2) Ocultar una librería del SBOM"
sed 's/fastapi/otra-cosa/g' salida/sbom.json >salida/sbom-alterado.json
if cosign verify-blob "${COSIGN_VERIFICA[@]}" --bundle salida/sbom.sigstore.json salida/sbom-alterado.json >"$LOG" 2>&1; then
  echo "   MAL: aceptó el SBOM alterado"; exit 1
fi
rm salida/sbom-alterado.json
echo "   DETECTADO por cosign: $(tail -1 "$LOG")"

echo "3) Hacer pasar la imagen por firmada con otra clave"
OTRA="$(mktemp -d)"; trap 'rm -rf "$OTRA"' EXIT
COSIGN_PASSWORD=x cosign generate-key-pair --output-key-prefix "$OTRA/otra" >/dev/null 2>&1
if cosign verify "${COSIGN_HTTP[@]}" --key "$OTRA/otra.pub" --rekor-threshold=0 "$REF" >"$LOG" 2>&1; then
  echo "   MAL: aceptó otra clave"; exit 1
fi
echo "   DETECTADO por cosign: $(tail -1 "$LOG")"
echo "OK: los tres intentos fallaron"
