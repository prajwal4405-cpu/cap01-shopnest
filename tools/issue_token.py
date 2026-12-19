#!/usr/bin/env python3
"""Mint a test JWT for the ShopNest service.

Usage: python3 tools/issue_token.py --key-file signing.key --sub C-1001 [--role customer|support] [--minutes 15]
Requires: pip install pyjwt
"""
import argparse
import time

import jwt

p = argparse.ArgumentParser()
p.add_argument("--key-file", required=True)
p.add_argument("--sub", required=True)
p.add_argument("--role", default="customer", choices=["customer", "support"])
p.add_argument("--minutes", type=int, default=15)
a = p.parse_args()
key = open(a.key_file).read().strip()
print(jwt.encode({"sub": a.sub, "role": a.role, "exp": int(time.time()) + a.minutes * 60}, key, algorithm="HS256"))
