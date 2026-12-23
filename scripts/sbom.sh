#!/usr/bin/env bash
# Genera el SBOM CycloneDX a partir de la imagen construida.
. "$(dirname "$0")/comun.sh"
docker run --rm -v "$PWD/salida:/salida:ro" "$SYFT" \
  docker-archive:/salida/imagen.tar -q -o cyclonedx-json >salida/sbom.json
echo "SBOM generado: salida/sbom.json"
