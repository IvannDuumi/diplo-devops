#!/usr/bin/env bash
# Firma la imagen, le adjunta el SBOM firmado y firma el archivo del SBOM.
. "$(dirname "$0")/comun.sh"
cargar_clave
REF="$(leer_ref)"

cosign sign "${COSIGN_HTTP[@]}" "${COSIGN_FIRMA[@]}" "$REF"
cosign attest "${COSIGN_HTTP[@]}" "${COSIGN_FIRMA[@]}" --type cyclonedx --predicate salida/sbom.json "$REF"
cosign sign-blob "${COSIGN_FIRMA[@]}" --bundle salida/sbom.sigstore.json salida/sbom.json >/dev/null
echo "OK: imagen y SBOM firmados"
