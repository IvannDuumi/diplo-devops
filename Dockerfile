# Base fijada por digest: el tag puede cambiar, el digest no.
ARG BASE=python:3.13-slim-trixie@sha256:608ead88b4be5e5f73e861b3fc7cc07076c9565a907051140a252e4d7be36534

# Etapa 1: instala las dependencias (lo que sobra queda acá)
FROM ${BASE} AS dependencias
COPY requirements.txt .
# --require-hashes: rechaza un paquete si su contenido no es el esperado.
# --no-compile: los .pyc llevan fecha y harían que cada build sea distinto.
RUN pip install --no-cache-dir --no-compile --require-hashes \
    --target /dependencias -r requirements.txt

# Etapa 2: imagen final, solo con lo necesario para correr
FROM ${BASE}
ARG VERSION=dev
ARG REVISION=desconocida
LABEL org.opencontainers.image.title="MiStock" \
      org.opencontainers.image.description="API de stock con alertas de faltantes" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${REVISION}"
ENV APP_VERSION="${VERSION}" \
    PYTHONPATH=/dependencias \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /srv
COPY --from=dependencias /dependencias /dependencias
COPY app/ ./app/
# Usuario sin privilegios
USER 10001
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
    CMD ["python", "-c", "import urllib.request as u; u.urlopen('http://127.0.0.1:8000/health')"]
CMD ["python", "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
