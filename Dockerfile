# Imagen para correr el dashboard en cualquier servidor con Docker (VPS, Cloud Run,
# Azure, etc.). Misma versión de R y de paquetes que en desarrollo (renv.lock).
#
#   docker build -t precios-fruta .
#   docker run -p 3838:3838 -v "$PWD/data:/app/data" -v "$PWD/models:/app/models" precios-fruta
#
# Con los volúmenes montados, correr la actualización mensual en el mismo servidor
# deja los archivos nuevos y la app los toma sola, sin reiniciar el contenedor:
#   docker run --rm -v "$PWD/data:/app/data" -v "$PWD/models:/app/models" -v "$PWD/logs:/app/logs" \
#     precios-fruta Rscript scripts/actualizar_todo.R
FROM rocker/r-ver:4.6.2

RUN apt-get update && apt-get install -y --no-install-recommends \
      libcurl4-openssl-dev libssl-dev libxml2-dev zlib1g-dev libarchive-tools \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Paquetes primero (capa que se reutiliza mientras renv.lock no cambie). Binarios de
# Posit Package Manager para Ubuntu 26.04 (resolute, la base de rocker/r-ver:4.6.2):
# instalar no compila nada.
ENV RENV_CONFIG_REPOS_OVERRIDE=https://packagemanager.posit.co/cran/__linux__/resolute/latest
COPY renv.lock renv.lock
RUN R -q -e "install.packages('renv', repos = Sys.getenv('RENV_CONFIG_REPOS_OVERRIDE'))" \
 && R -q -e "renv::restore(lockfile = 'renv.lock', library = .libPaths()[1], prompt = FALSE)"

COPY app.R ./
COPY R/ R/
COPY modules/ modules/
COPY www/ www/
COPY scripts/ scripts/
COPY data/processed/ data/processed/
COPY data/raw/odepa/ data/raw/odepa/
COPY models/ models/

EXPOSE 3838
CMD ["R", "-q", "-e", "shiny::runApp('/app', host = '0.0.0.0', port = 3838)"]
