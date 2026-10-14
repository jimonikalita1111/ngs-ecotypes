#!/usr/bin/env bash
# One-time setup on WSL Ubuntu 24.04: R + EcoTyper dependencies, EcoTyper itself, Python venv.
# Run from the repo root:  bash envs/setup_wsl.sh
set -euo pipefail
cd "$(dirname "$0")/.."
SUDO=$([ "$(id -u)" -eq 0 ] && echo "" || echo "sudo")

echo "== 1/4  System packages + R (apt) =="
$SUDO apt-get update -qq
$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
  python3-venv python3-dev build-essential gfortran git rsync pigz \
  libcurl4-openssl-dev libssl-dev libxml2-dev \
  r-base-core r-base-dev r-cran-nmf r-cran-data.table r-cran-ggplot2 r-cran-reshape2 \
  r-cran-viridis r-cran-cluster r-cran-argparse r-cran-circlize r-cran-cowplot \
  r-cran-doparallel r-cran-colorspace r-cran-rcolorbrewer r-cran-plyr r-cran-matrix \
  r-cran-matrixstats r-cran-yaml r-cran-ncdf4 r-bioc-complexheatmap r-bioc-biobase

echo "== 2/4  R packages not in apt (config, HiClimR, matrixTests) =="
mkdir -p "$HOME/R/library"
grep -q R_LIBS_USER "$HOME/.Renviron" 2>/dev/null || echo "R_LIBS_USER=$HOME/R/library" >> "$HOME/.Renviron"
Rscript -e '
  lib <- Sys.getenv("R_LIBS_USER"); .libPaths(c(lib, .libPaths()))
  need <- c("config","HiClimR","matrixTests")
  miss <- need[!need %in% rownames(installed.packages())]
  if (length(miss)) install.packages(miss, lib = lib, repos = "https://cloud.r-project.org", Ncpus = 4)
  ok <- sapply(need, requireNamespace, quietly = TRUE); print(ok)
  if (!all(ok)) quit(status = 1)'

echo "== 3/4  EcoTyper (pinned version) =="
ECO_COMMIT=11408e71900e15829cf4f33e1331ce47c053472d
if [ ! -d tools/ecotyper ]; then
  mkdir -p tools
  git clone -q https://github.com/digitalcytometry/ecotyper tools/ecotyper
fi
git -C tools/ecotyper checkout -q "$ECO_COMMIT"
echo "EcoTyper at $(git -C tools/ecotyper rev-parse --short HEAD)"

echo "== 4/4  Python virtual environment (.venv) =="
[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q --upgrade pip
.venv/bin/pip install -q -r envs/requirements.txt
.venv/bin/python -m ipykernel install --user --name ngs-ecotypes --display-name "Python (ngs-ecotypes)" >/dev/null
.venv/bin/nbstripout --install   # strip notebook outputs before every commit

echo; echo "Setup finished. Now run:  .venv/bin/python envs/check_env.py"
