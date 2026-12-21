#!/bin/bash
# P6 failure drill. Start load first in another terminal:
#   TOKEN=$(python3 tools/issue_token.py --key-file ~/secure/signing.key --sub C-1001 --minutes 60)
#   k6 run -e BASE_URL=<url> -e TOKEN=$TOKEN -e RATE=20 -e DURATION=5m scripts/load.js
# Usage: recovery/failure-drill.sh aws|azure
set -euo pipefail
ts() { date -u +%Y-%m-%dT%H:%M:%SZ; }
LOG=recovery/drill-log.md
if [ "$1" = "aws" ]; then
  C=$(terraform -chdir=infra/aws output -raw ecs_cluster); S=$(terraform -chdir=infra/aws output -raw ecs_service)
  URL=$(terraform -chdir=infra/aws output -raw aws_url)
  T=$(aws ecs list-tasks --cluster "$C" --service-name "$S" --query 'taskArns[0]' --output text)
  echo "| aws | inject | $(ts) | stop-task $T |" | tee -a $LOG
  aws ecs stop-task --cluster "$C" --task "$T" --reason drill > /dev/null
  sleep 20
  until [ "$(aws ecs describe-services --cluster "$C" --services "$S" --query 'services[0].runningCount' --output text)" = "2" ] \
        && [ "$(curl -s -o /dev/null -w '%{http_code}' "$URL/health")" = "200" ]; do sleep 10; done
  echo "| aws | recovered | $(ts) | runningCount=2, /health 200 |" | tee -a $LOG
else
  RG=$(terraform -chdir=infra/azure output -raw resource_group); VM=$(terraform -chdir=infra/azure output -raw vm_name)
  URL=$(terraform -chdir=infra/azure output -raw azure_url)
  echo "| azure | inject | $(ts) | docker kill app |" | tee -a $LOG
  az vm run-command invoke -g "$RG" -n "$VM" --command-id RunShellScript --scripts 'docker kill app' -o none
  until [ "$(curl -s -o /dev/null -w '%{http_code}' -m 5 "$URL/health")" = "200" ]; do sleep 5; done
  echo "| azure | recovered | $(ts) | /health 200 |" | tee -a $LOG
fi
echo "Detect time: take it from alarm history (aws cloudwatch describe-alarm-history) / Azure alert fired time."
