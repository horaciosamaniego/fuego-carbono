#!/usr/bin/env bash
set -euo pipefail

# Create and enter target directory
TARGET_DIR="data/raw/noon2022"
mkdir -p "$TARGET_DIR"
cd "$TARGET_DIR"

BASE_URL="https://zenodo.org/records/17645053/files"

echo "==> Downloading Irrecoverable Carbon Data files..."
wget -c -O 01_Irrecoverable_Carbon_Total_v1a_2024.zip "${BASE_URL}/01_Irrecoverable_Carbon_Total_v1a_2024.zip?download=1"
wget -c -O 12_Uncertainty_Irrecoverable_Carbon.zip    "${BASE_URL}/12_Uncertainty_Irrecoverable_Carbon.zip?download=1"
wget -c -O update_summary_2025.pdf                     "${BASE_URL}/21_Irrecoverable%20Carbon%20Data%20Update%20Summary_2025.pdf?download=1"

echo -e "\n==> Archive Contents 01_Irrecoverable_Carbon_Total_v1a_2024.zip:"
unzip -l 01_Irrecoverable_Carbon_Total_v1a_2024.zip

echo -e "\n==> Archive Contents 12_Uncertainty_Irrecoverable_Carbon.zip:"
unzip -l 12_Uncertainty_Irrecoverable_Carbon.zip