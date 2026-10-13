#!/usr/bin/env bash
# Downloads all raw data from the GitHub Release and verifies it.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p data/raw/visium_zenodo
gh release download data-v1 -D data/raw --skip-existing \
  -p 'count_matrix_sparse.mtx.gz' -p 'count_matrix_barcodes.tsv' \
  -p 'count_matrix_genes.tsv' -p 'metadata.csv'
gh release download data-v1 -D data/raw/visium_zenodo --skip-existing \
  -p 'filtered_count_matrices.tar.gz' -p 'spatial.tar.gz' -p 'metadata.tar.gz'
cd data/raw && sha256sum -c ../checksums.sha256 && echo "All data OK"
