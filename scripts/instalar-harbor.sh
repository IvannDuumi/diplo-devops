#!/usr/bin/env bash
# Descarga e instala Harbor con Docker Compose en la carpeta harbor/.
. "$(dirname "$0")/comun.sh"
HARBOR_VERSION="v2.15.4"
PAQUETE="harbor-online-installer-$HARBOR_VERSION.tgz"
: "${HARBOR_ADMIN_PASSWORD:?Definí HARBOR_ADMIN_PASSWORD en el archivo .env}"

if [ -f harbor/harbor.yml ]; then
  echo "Harbor ya está instalado. Para iniciarlo: cd harbor && sudo docker compose up -d"
  exit 0
fi
getent hosts "$REGISTRY" >/dev/null || { echo "Falta $REGISTRY en /etc/hosts: ver README, paso 1" >&2; exit 1; }

[ -f "salida/$PAQUETE" ] || curl -fL -o "salida/$PAQUETE" \
  "https://github.com/goharbor/harbor/releases/download/$HARBOR_VERSION/$PAQUETE"
tar -xzf "salida/$PAQUETE"
rm "salida/$PAQUETE"

# Sin HTTPS (es local) y con los datos dentro de la carpeta del proyecto.
sed -e "s|^hostname:.*|hostname: $REGISTRY|" \
    -e "s|^harbor_admin_password:.*|harbor_admin_password: $HARBOR_ADMIN_PASSWORD|" \
    -e "s|^data_volume:.*|data_volume: $PWD/harbor/data|" \
    -e '/^https:/,/private_key:/s/^/#/' \
    harbor/harbor.yml.tmpl >harbor/harbor.yml
cd harbor
sudo ./install.sh --with-trivy
echo "Harbor listo en http://$REGISTRY (usuario admin)"
