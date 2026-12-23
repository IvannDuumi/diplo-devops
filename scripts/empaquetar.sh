#!/usr/bin/env bash
# Arma el archivo de la entrega. Lista explícita: así nunca entra cosign.key.
. "$(dirname "$0")/comun.sh"
SALIDA="${1:-Proyecto 3_Equipo4.tar.gz}"

ARCHIVOS=(README.md GUION.md .env.ejemplo Dockerfile .dockerignore .gitignore requirements.in requirements.txt
  requirements-dev.in requirements-dev.txt cosign.pub cosign-signing.json app/main.py app/__init__.py
  tests/test_main.py scripts .github terraform/main.tf terraform/variables.tf terraform/outputs.tf
  salida)
[ -f terraform/.terraform.lock.hcl ] && ARCHIVOS+=(terraform/.terraform.lock.hcl)
[ -d capturas ] && ARCHIVOS+=(capturas) || echo "Aviso: falta la carpeta capturas/"
tar -czf "$SALIDA" --exclude=__pycache__ "${ARCHIVOS[@]}"
echo "Entrega lista: $SALIDA ($(du -h "$SALIDA" | cut -f1))"
