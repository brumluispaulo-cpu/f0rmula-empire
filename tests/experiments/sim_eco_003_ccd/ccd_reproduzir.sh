#!/usr/bin/env bash
# FEM-CCD — reprodução completa da SIM-ECO-003 (C0 + S1–S4).
set -euo pipefail
cd "$(dirname "$0")"
PY=${PY:-python3.12}
mkdir -p results/raw
$PY ccd_test_engine.py
for s in C0 S1 S2 S3 S4; do
  $PY ccd_engine.py "$s" --runs 128 --years 100 --first-seed 530001 --output "results/raw/$s.csv.gz"
done
$PY ccd_verify.py results/raw/{C0,S1,S2,S3,S4}.csv.gz
$PY ccd_analyze.py --raw results/raw --control results/raw/C0.csv.gz --out results
$PY ccd_compare_prior.py
(cd results/raw && sha256sum -c ../../MANIFESTO-SHA256-BRUTOS.txt)
