FROM rocker/r-ver:4.4.0

LABEL maintainer="camtrap_ecology_analytics"
LABEL description="Reproducible camera-trap ecology analytics — South-Central Bhutan"

# System libraries required by sf, terra, ggplot2, and GDAL-backed packages
RUN apt-get update && apt-get install -y --no-install-recommends \
      libgdal-dev \
      libgeos-dev \
      libproj-dev \
      libudunits2-dev \
      libssl-dev \
      libcurl4-openssl-dev \
      libfontconfig1-dev \
      libharfbuzz-dev \
      libfribidi-dev \
      libpng-dev \
      libtiff5-dev \
      libjpeg-dev \
      python3 \
      python3-pip \
      python3-venv \
      git \
    && rm -rf /var/lib/apt/lists/*

# Install renv (pinned to the version used during development)
RUN Rscript -e "install.packages('renv', repos='https://cloud.r-project.org')"

WORKDIR /project

# Copy lockfile first so Docker cache is invalidated only when deps change
COPY renv.lock renv.lock
COPY .Rprofile .Rprofile
COPY renv/activate.R renv/activate.R

# Restore R packages from lockfile into a project-local library
RUN Rscript -e "renv::consent(TRUE); renv::settings\$use.cache(FALSE); renv::restore(prompt=FALSE)"

# Copy Python requirements and install
COPY requirements.txt requirements.txt
RUN pip3 install --no-cache-dir -r requirements.txt

# Copy remaining project files (images/ and 08_results/ are excluded via .dockerignore)
COPY . .

# Default: run the full pipeline
CMD ["Rscript", "run_all.R"]
