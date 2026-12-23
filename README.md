# MiStock: build, SBOM y firma

**PIN Grupo 4 · Proyecto 3: Build & Package + Seguridad en GitHub**

API de stock en Python que se prueba, se empaqueta, se firma y se publica de forma automática. Harbor solo permite descargar imágenes firmadas.

```mermaid
flowchart LR
  A[git push] --> B
  subgraph J1[Job 1: runner de GitHub]
    B[Tests] --> C[Imagen Docker] --> D[Generar y validar SBOM]
  end
  subgraph J2[Job 2: runner propio]
    F[Publicar en Harbor] --> G[Firmar con cosign] --> H[Verificar firmas] --> I[Rechazar alteraciones]
  end
  D --> F
  T[Terraform] -. configura .-> F
```

Si un paso falla, los siguientes no se ejecutan. El job 1 corre en una máquina descartable de GitHub; el job 2, en la nuestra, porque es la que llega a Harbor. El job 2 vuelve a construir la imagen desde el mismo commit y firma esa.

## Qué hace la API

| Endpoint | Función |
|---|---|
| `GET /health` | Estado y versión |
| `GET /productos` | Lista los productos |
| `POST /productos` | Crea un producto |
| `GET /productos/{codigo}` | Muestra un producto |
| `PUT /productos/{codigo}` | Modifica nombre y mínimo |
| `DELETE /productos/{codigo}` | Borra un producto |
| `POST /productos/{codigo}/entrada` | Suma stock |
| `POST /productos/{codigo}/venta` | Resta stock, sin permitir que quede negativo |
| `GET /alertas` | Productos en el mínimo o por debajo |

Los datos se guardan en memoria: se borran al reiniciar.

## Puesta en marcha

Se necesita una PC con **Ubuntu** (o WSL2 con Ubuntu), 8 GB de RAM, y estos programas: Docker Engine con Compose y Buildx, Git, Python 3, [Terraform](https://developer.hashicorp.com/terraform/install) y [cosign](https://docs.sigstore.dev/cosign/system_config/installation/) 3.x.

En WSL2 conviene instalar Docker Engine dentro de Ubuntu. Docker Desktop corre en otra máquina virtual y no ve el nombre `harbor.local` definido en Ubuntu.

### 1. Preparar la PC

Darle un nombre local a Harbor:

```bash
echo "127.0.0.1 harbor.local" | sudo tee -a /etc/hosts
```

Permitir que Docker use ese registro sin HTTPS. Agregar esto a `/etc/docker/daemon.json` (si el archivo ya existe, sumar solo la línea):

```json
{
  "insecure-registries": ["harbor.local"]
}
```

```bash
sudo systemctl restart docker
```

### 2. Instalar Harbor

```bash
cp .env.ejemplo .env
```

Editar `.env` y elegir la contraseña del administrador (va en las dos primeras variables). Después:

```bash
scripts/instalar-harbor.sh
```

Comprobar que abre http://harbor.local con el usuario `admin`.

### 3. Configurar Harbor con Terraform

```bash
set -a; . ./.env; set +a
```

```bash
terraform -chdir=terraform init
```

```bash
terraform -chdir=terraform apply
```

Crea el proyecto privado `mistock`, el bloqueo de imágenes sin firma y una cuenta robot que solo puede leer y publicar en ese proyecto. Para ver la contraseña del robot y copiarla en `HARBOR_PASSWORD` dentro de `.env`:

```bash
terraform -chdir=terraform output -raw robot_password
```

### 4. Crear la clave de firma

```bash
cosign generate-key-pair
```

Pide una contraseña: guardarla en `COSIGN_PASSWORD` dentro de `.env`. Genera dos archivos:

- `cosign.pub`: clave pública. **Se sube** al repositorio.
- `cosign.key`: clave privada. **Nunca se sube ni se entrega** (ya está en `.gitignore`).

### 5. Probar en la PC, sin GitHub

```bash
scripts/construir.sh && scripts/sbom.sh && python3 scripts/validar_sbom.py salida/sbom.json requirements.txt
```

```bash
scripts/publicar.sh && scripts/firmar.sh && scripts/verificar.sh
```

### 6. Conectar GitHub

1. Crear un repositorio **privado** y subir el proyecto. Tiene que ser privado porque el runner es una PC propia.
2. En **Settings → Actions → Runners → New self-hosted runner**, elegir Linux y seguir los pasos que muestra GitHub. El usuario del runner tiene que poder usar Docker sin `sudo`.
3. En **Settings → Secrets and variables → Actions**, crear:

| Secret | Valor |
|---|---|
| `HARBOR_USER` | `robot$mistock+ci` |
| `HARBOR_PASSWORD` | La contraseña del robot (paso 3) |
| `COSIGN_PRIVATE_KEY` | El contenido completo de `cosign.key` |
| `COSIGN_PASSWORD` | La contraseña elegida en el paso 4 |

Cada push a `main` ejecuta el pipeline. El segundo job usa un runner propio porque los de GitHub no pueden llegar a un Harbor que está en una PC local.

## Demostraciones

| Comando | Qué demuestra |
|---|---|
| `scripts/reproducible.sh` | Dos builds sin caché dan el mismo SHA-256 |
| `scripts/demo-ataque.sh` | Fallan una imagen sin firma, un SBOM alterado y una clave ajena |

Para usar la API (después de publicar y firmar):

```bash
docker run --rm -p 8000:8000 harbor.local/mistock/api:1.0.0
```

y abrir http://localhost:8000/docs.

## Decisiones técnicas

- **Reproducible:** imagen base fijada por digest, dependencias con versión y hash, y fechas fijadas en la del último commit.
- **Se firma el digest, no el tag:** un tag se puede mover a otra imagen; el digest identifica el contenido exacto.
- **El SBOM se firma dos veces:** adjunto a la imagen en Harbor (`cosign attest`) y como archivo (`salida/sbom.sigstore.json`), para verificarlo sin Harbor.
- **La validación del SBOM no mira solo el formato:** compara contra `requirements.txt` y falla si falta una dependencia.
- **Acciones de GitHub fijadas por commit:** nadie puede cambiar el código que ejecuta el pipeline moviendo un tag.
- **Contenedor sin root.**

## Limitaciones conocidas

- **Harbor comprueba que exista una firma, no de quién es.** Quien valida que sea la nuestra es `cosign verify` con `cosign.pub`, en el pipeline.
- **No se usa Rekor**, el registro público de firmas, para no publicar datos del proyecto. Por eso cosign muestra la advertencia `Skipping tlog verification`. Se pierde la prueba pública de cuándo se firmó.
- **Harbor usa HTTP** porque es local. En producción debe llevar HTTPS.
- La cuenta robot vence a los 90 días.
- El estado de Terraform (`terraform.tfstate`) contiene la contraseña del robot: no se sube ni se entrega.

## Entrega

Guardar las capturas en `capturas/` y ejecutar:

```bash
scripts/empaquetar.sh
```

Genera `Proyecto 3_Equipo4.tar.gz` con el código, la imagen, el SBOM, las firmas y los logs de publicación.

| Criterio | Dónde está |
|---|---|
| Build y empaquetado (25%) | `Dockerfile`, `salida/imagen.tar`, `scripts/reproducible.sh` |
| Seguridad (25%) | `salida/sbom.json`, `salida/sbom.sigstore.json`, `salida/verificacion-*.json` |
| Publicación (20%) | `salida/publicacion.log`, `salida/referencia.txt` |
| IaC (15%) | `terraform/` |
| Documentación (15%) | `README.md`, `capturas/` |
