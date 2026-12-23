#!/usr/bin/env bash
# Publica en Harbor y guarda el log y el digest resultante.
. "$(dirname "$0")/comun.sh"

entrar_harbor
docker push "$IMAGEN" 2>&1 | tee salida/publicacion.log
DIGEST="$(grep -oE 'sha256:[0-9a-f]{64}' salida/publicacion.log | tail -1)"
[ -n "$DIGEST" ] || { echo "No se pudo obtener el digest" >&2; exit 1; }
echo "$REPO@$DIGEST" | tee salida/referencia.txt
