#!/usr/bin/env bash
# Usage: ./scripts/idor-test.sh BASE_URL KEY_FILE [ATTEMPTS]
DIR="$(cd "$(dirname "$0")" && pwd)"
python3 "$DIR/../tools/idor_test.py" --base-url "${1:?BASE_URL}" --key-file "${2:?KEY_FILE}" --attempts "${3:-100}"
