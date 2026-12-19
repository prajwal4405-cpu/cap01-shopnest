#!/usr/bin/env python3
"""IDOR test: tries N cross-customer order reads and counts successes (must be 0).

Usage: python3 tools/idor_test.py --base-url http://HOST --key-file signing.key [--attempts 100]
Orders O-5001..O-5200 belong to customers C-1001..C-1020 in rotation (order i -> customer i % 20).
"""
import argparse
import random
import subprocess
import sys
import urllib.error
import urllib.request

p = argparse.ArgumentParser()
p.add_argument("--base-url", required=True)
p.add_argument("--key-file", required=True)
p.add_argument("--attempts", type=int, default=100)
a = p.parse_args()

import jwt, time  # noqa: E402
key = open(a.key_file).read().strip()
rng = random.Random()
ok_hits, codes = 0, {}
for _ in range(a.attempts):
    i = rng.randrange(200)
    owner = 1001 + i % 20
    attacker = owner
    while attacker == owner:
        attacker = rng.randint(1001, 1020)
    tok = jwt.encode({"sub": f"C-{attacker}", "role": "customer", "exp": int(time.time()) + 300}, key, algorithm="HS256")
    req = urllib.request.Request(f"{a.base_url.rstrip('/')}/orders/O-{5001 + i}", headers={"Authorization": f"Bearer {tok}"})
    try:
        code = urllib.request.urlopen(req, timeout=10).status
    except urllib.error.HTTPError as e:
        code = e.code
    except Exception as e:
        code = type(e).__name__
    codes[code] = codes.get(code, 0) + 1
    if code == 200:
        ok_hits += 1
print(f"attempts={a.attempts} cross_customer_successes={ok_hits} status_codes={codes}")
print("RESULT: PASS" if ok_hits == 0 and codes.get(404, 0) == a.attempts else "RESULT: FAIL")
sys.exit(0 if ok_hits == 0 else 1)
