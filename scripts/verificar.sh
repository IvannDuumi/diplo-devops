#!/usr/bin/env bash
# Verifica las firmas con la clave pública. Si algo no coincide, corta.
. "$(dirname "$0")/comun.sh"
REF="$(leer_ref)"

cosign verify "${COSIGN_HTTP[@]}" "${COSIGN_VERIFICA[@]}" "$REF" >salida/verificacion-imagen.json
cosign verify-attestation "${COSIGN_HTTP[@]}" "${COSIGN_VERIFICA[@]}" --type cyclonedx "$REF" >salida/verificacion-sbom.json
cosign verify-blob "${COSIGN_VERIFICA[@]}" --bundle salida/sbom.sigstore.json salida/sbom.json
echo "OK: firmas válidas para $REF"
