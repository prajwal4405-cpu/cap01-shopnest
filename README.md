# Capstone 01 starter kit — ShopNest order-status service

Capstone brief: **Capstone 01 – Retail Customer Portal** (PDF from your trainer).

> **You do not write or change application code.** Everything under `app/` is provided. You containerise it, deploy
> it to AWS and Azure, secure it, automate it, monitor it, break it on purpose, and tear it down.

## What the application does

Customers look up their own orders with a signed token (JWT). The app refuses to show another customer's order (returns 404 and logs event=idor_probe). It needs a token-signing key, which you store in S3 (SSE-KMS) on AWS and in Key Vault on Azure.

## What's in this kit

| Path | What it is |
|---|---|
| `app/` | Application source: `main.py`, `platform_lib.py` (shared logging/secrets/storage helpers) |
| `requirements.txt` | Python dependencies (pinned) |
| `scripts/` | Smoke tests, scenario tests and k6 load scripts |
| `README.md` | This file |

You add: `Dockerfile`, `.dockerignore`, `infra/aws`, `infra/azure`, `.github/workflows/`, and the evidence folders listed in your brief.

## Run it locally first (no Docker)

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
KIT=$PWD; cd app && SIGNING_KEY_SOURCE=file://$KIT/signing.key GIT_SHA=local uvicorn main:app --host 0.0.0.0 --port 8080
# new terminal, from the kit root:
./scripts/smoke.sh http://localhost:8080 signing.key
```

## How to run it in a container (what your Dockerfile must achieve)

- Python 3.12 base image; install `requirements.txt`; copy `app/` into the working directory.
- Start command: `uvicorn main:app --host 0.0.0.0 --port <PORT>` (use the port your trainer assigned).
- Run as a non-root user; add a `HEALTHCHECK` on the health path; pass `GIT_SHA` as a build argument → environment variable.
- Logs go to stdout as JSON — don't write log files.

## Secrets you create first

```bash
python3 -c "import secrets;print(secrets.token_urlsafe(32))" > signing.key   # never commit this file
aws s3 cp signing.key s3://<bucket>/secrets/signing.key --sse aws:kms --sse-kms-key-id <cmk-arn>
az keyvault secret set --vault-name <vault> -n signing-key --file signing.key
```

## Settings (environment variables)

| Variable | Purpose | Default |
|---|---|---|
| `SIGNING_KEY_SOURCE` | Where the signing key lives: s3://bucket/secrets/signing.key · keyvault://<vault>/<secret> · file:///path (local only) | — (required) |
| `KEY_REFRESH_SECONDS` | How often the key is re-read; if it can't be read, /health returns 503 and API calls return 503 KEY_UNAVAILABLE | 30 |
| `GIT_SHA` | Short commit SHA, reported by /version | unknown |
| `IMAGE_DIGEST` | Image digest you deployed (set by your pipeline), reported by /version | unknown |
| `CLOUD / REGION` | aws or azure / region name, reported by /version and in every log line | local |
| `LOG_FORMAT` | json (one JSON object per line on stdout) or text | json |
| `SEED` | Your learner seed from the trainer; makes your synthetic data unique | 1000 |
| `FAULT_RATE` | 0.0–1.0 share of API requests that return 500 (never /health or /version) | 0 |

## Endpoints you will test (not build)

| Endpoint | Behaviour |
|---|---|
| `GET /health` | 200 when the signing key is loaded, else 503 |
| `GET /version` | release info |
| `GET /orders/{orderId}` | Bearer token required; 200 own order, 404 someone else's, 400 bad ID, 401 bad token |
| `GET /customers/{id}/orders?limit=5` | support-role token only |

Seed data: Orders O-5001…O-5200 belong to customers C-1001…C-1020 in rotation (O-5001→C-1001, O-5002→C-1002 …).

## Scripts

| Script | Purpose |
|---|---|
| `scripts/smoke.sh BASE_URL KEY_FILE` | 9 functional checks |
| `scripts/idor-test.sh BASE_URL KEY_FILE [N]` | N cross-customer reads; must report 0 successes |
| `tools/issue_token.py --key-file KEY --sub C-1001 [--role support]` | mint a test token |
| `scripts/load.js (k6)` | steady load for failure drills |

All shell scripts need `bash`, `curl` and `python3`. k6 scripts need [k6](https://k6.io). Run scripts from the kit root.

## Rules

- Never commit secrets, key files or `local-secrets/`. Run `gitleaks detect` before every push.
- Synthetic data only. Deploy only in your approved sandbox, regions and budget.
