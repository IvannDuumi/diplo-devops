#!/usr/bin/env bash
# Construye dos veces sin caché y compara el resultado byte a byte.
. "$(dirname "$0")/comun.sh"

for i in 1 2; do
  BUILD_EXTRA="${BUILD_EXTRA:-} --no-cache" scripts/construir.sh >/dev/null 2>"salida/build-$i.log" \
    || { cat "salida/build-$i.log" >&2; exit 1; }
  sha256sum <salida/imagen.tar | cut -d' ' -f1 >"salida/hash-$i.txt"
  echo "Build $i: $(cat "salida/hash-$i.txt")"
done
cmp salida/hash-1.txt salida/hash-2.txt
echo "OK: los dos builds son idénticos"
