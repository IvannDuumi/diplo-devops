#!/usr/bin/env bash
# Construye la imagen de forma reproducible y la exporta a un archivo.
. "$(dirname "$0")/comun.sh"

REVISION="${REVISION:-$(git rev-parse HEAD 2>/dev/null || echo sin-git)}"
# Todas las fechas de la imagen se fijan en la del último commit.
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct 2>/dev/null || echo 1735689600)}"

# shellcheck disable=SC2086
docker buildx build . ${BUILD_EXTRA:-} \
  --build-arg VERSION="$VERSION" --build-arg REVISION="$REVISION" \
  --provenance=false --sbom=false \
  --output "type=docker,name=$IMAGEN,dest=salida/imagen.tar,rewrite-timestamp=true"
docker load -i salida/imagen.tar
