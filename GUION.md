# Guion de la presentación (unos 10 minutos)

| Quién | Tema | Qué muestra |
|---|---|---|
| **1. App y Docker** | El problema y la app (2 min) | `/docs`, los tests, el `Dockerfile`, `scripts/reproducible.sh` |
| **2. Harbor y Terraform** | Dónde se guarda (2 min) | `main.tf`, el proyecto y la política en Harbor |
| **3. Pipeline** | El recorrido (3 min) | Un `git push` y los pasos en GitHub |
| **4. Seguridad** | Por qué se puede confiar (3 min) | El SBOM, las firmas y `scripts/demo-ataque.sh` |

**Apertura:** "Cuando descargás una app, ¿cómo sabés qué tiene adentro y que nadie la modificó?"

**Cierre:** correr `scripts/demo-ataque.sh`. Los tres intentos fallan.

## Antes de presentar

- Harbor y el runner encendidos, y una ejecución del pipeline ya en verde.
- `scripts/reproducible.sh` y `scripts/demo-ataque.sh` probados ese día.
- Un video de respaldo, por si falla internet.

## Capturas para la entrega

1. Los dos jobs del pipeline en verde, con todos sus pasos, incluidos `Set up job` y los `Post`.
2. Los tests, la validación del SBOM y la verificación de firmas abiertos.
3. La imagen en Harbor con su firma.
4. La política de cosign activada en el proyecto de Harbor.
5. La salida de `terraform apply`, sin contraseñas a la vista.
6. La salida de `scripts/demo-ataque.sh`.

## Preguntas probables

**¿Qué diferencia hay entre SBOM y firma?** El SBOM dice qué contiene la imagen. La firma prueba quién la firmó y que no cambió.

**¿El SBOM dice si es segura?** No, solo lista componentes. Para buscar fallas conocidas está el escaneo de Trivy en Harbor.

**¿Por qué firman el digest y no el tag?** Porque el tag se puede mover a otra imagen y el digest no.

**¿Harbor verifica que la firma sea de ustedes?** No, solo que exista una. La identidad la verifica cosign con nuestra clave pública.

**¿Qué pasa si roban la clave privada?** Podrían firmar en nuestro nombre. Hay que generar otra, cambiar `cosign.pub` y volver a firmar las versiones válidas.

**¿Por qué dos jobs?** El primero prueba y construye en una máquina descartable de GitHub. Solo si pasa, el segundo publica y firma en nuestra máquina, que es la única que llega a Harbor.

**¿Por qué el repositorio es privado?** Porque el runner ejecuta lo que diga el repositorio dentro de nuestra máquina.

**¿Por qué firman con clave y no con la identidad de GitHub (OIDC)?** Con OIDC no hay clave que cuidar, pero la firma queda en un registro público. Con clave propia no se publica nada, a cambio de tener que protegerla.

**¿Qué hace que el build sea reproducible?** Base por digest, dependencias con hash y fechas fijas: el mismo commit da la misma imagen.
