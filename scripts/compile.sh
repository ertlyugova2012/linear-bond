#!/usr/bin/env bash
set -euo pipefail

command -v solc >/dev/null 2>&1 || { echo solc is required >&2; exit 1; }

mkdir -p build
solc --bin --abi LinearBond.sol -o build --overwrite
echo artifacts written to build
