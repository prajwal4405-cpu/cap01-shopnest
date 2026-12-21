# Negative tests (fill "Captured result" with real output; save raw output in evidence/)

| # | Test | Exact command | Expected | Captured result |
|---|---|---|---|---|
| N1 | AWS identity without kms:Decrypt cannot read key | `aws sts assume-role --role-arn $(terraform -chdir=infra/aws output -raw deny_test_role_arn) --role-session-name denytest` → export creds → `aws s3api get-object --bucket $B --key secrets/signing.key out.bin` | AccessDenied | |
| N2 | Azure identity without Key Vault role is Forbidden | `az vm run-command invoke -g $RG -n $VM --command-id RunShellScript --scripts "az login --identity --username $(terraform -chdir=infra/azure output -raw deny_test_identity_client_id) --allow-no-subscriptions -o none && az keyvault secret show --vault-name $KV -n signing-key"` | Forbidden | |
| N3 | App fails closed (AWS) | set `task_role_allow_kms_decrypt=false`, apply, force new deployment, `curl -s -o /dev/null -w '%{http_code}' $ALB/health` + check logs for KEY_UNAVAILABLE | 503 | |
| N4 | App fails closed (Azure) | remove VM "Key Vault Secrets User" role (comment `vm_kv_secrets_user`, apply), `docker restart app`, `curl $AZ_URL/health` | 503 | |
| N5 | No secrets in repo/history | `gitleaks detect --source . --log-opts="--all"` | 0 leaks | |
| N6 | No key in image | `docker history --no-trunc <image>` and `docker run --rm --entrypoint sh <image> -c 'grep -r "<first chars of key>" / 2>/dev/null'` | nothing found | |
| N7 | Network: from a NON-allow-listed host | `nmap -Pn -p 22,80,443,3389,8080 $AZ_IP` and `nc -vz -w 3 $AZ_IP 22` | closed/filtered, timeout | |
| N8 | Task private IP not reachable | `curl -m 5 http://<task-private-ip>:8080/health` from outside | timeout | |
| N9 | IDOR | `./scripts/idor-test.sh $AWS_URL ~/secure/signing.key && ./scripts/idor-test.sh $AZ_URL ~/secure/signing.key` | `cross_customer_successes=0`, `RESULT: PASS` (each cloud) | |
