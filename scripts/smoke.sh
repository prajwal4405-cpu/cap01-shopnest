#!/usr/bin/env bash
# Usage: ./scripts/smoke.sh BASE_URL KEY_FILE
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/smoke_lib.sh"
KEY="${2:?usage: ./smoke.sh BASE_URL KEY_FILE}"
TOK=$(python3 "$DIR/../tools/issue_token.py" --key-file "$KEY" --sub C-1001)
SUP=$(python3 "$DIR/../tools/issue_token.py" --key-file "$KEY" --sub S-1 --role support)
check "health"                 200 "$BASE/health"
check "version"                200 "$BASE/version"; contains "version has git_sha" git_sha
check "own order"              200 -H "Authorization: Bearer $TOK" "$BASE/orders/O-5001"; contains "order body" '"customerId":"C-1001"'
check "other customer's order" 404 -H "Authorization: Bearer $TOK" "$BASE/orders/O-5002"
check "malformed order id"     400 -H "Authorization: Bearer $TOK" "$BASE/orders/abc"
check "no token"               401 "$BASE/orders/O-5001"
check "tampered token"         401 -H "Authorization: Bearer ${TOK}x" "$BASE/orders/O-5001"
check "support lookup"         200 -H "Authorization: Bearer $SUP" "$BASE/customers/C-1001/orders?limit=5"
check "customer on support route" 403 -H "Authorization: Bearer $TOK" "$BASE/customers/C-1001/orders"
finish
