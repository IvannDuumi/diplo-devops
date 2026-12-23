#!/usr/bin/env python3
"""Valida que el SBOM sea CycloneDX y liste todo lo que pide requirements.txt."""

import json
import re
import sys


def normalizar(nombre):
    return re.sub(r"[-_.]+", "-", nombre).lower()


ruta_sbom, ruta_requisitos = sys.argv[1:3]
with open(ruta_sbom, encoding="utf-8") as f:
    sbom = json.load(f)
if sbom.get("bomFormat") != "CycloneDX" or not sbom.get("specVersion"):
    sys.exit("ERROR: el archivo no es un SBOM CycloneDX")

python = {
    (normalizar(c["name"]), c.get("version"))
    for c in sbom.get("components", [])
    if c.get("purl", "").startswith("pkg:pypi/")
}
with open(ruta_requisitos, encoding="utf-8") as f:
    pedidas = {
        (normalizar(n), v)
        for n, v in re.findall(r"^([\w.-]+)==([^\s;\\]+)", f.read(), re.M)
    }

faltan = pedidas - python
if not pedidas or faltan:
    sys.exit(f"ERROR: dependencias que no figuran en el SBOM: {sorted(faltan)}")
print(
    f"OK: CycloneDX {sbom['specVersion']}, {len(sbom['components'])} componentes, "
    f"{len(pedidas)} dependencias de la app verificadas"
)
