# AWS CloudWatch Logs Insights (log group /ecs/<prefix>) – also saved by Terraform

## 1. IDOR probes
fields @timestamp, @message
| filter event = "idor_probe"
| sort @timestamp desc
| limit 50

## 2. Errors / KEY_UNAVAILABLE / trace a correlation ID (replace <ID>)
fields @timestamp, @message
| filter @message like /KEY_UNAVAILABLE|ERROR|error|<ID>/
| sort @timestamp desc
| limit 100

## Alarms
- <prefix>-idor-probe-spike   IdorProbeCount Sum >= 20 / 5 min -> SNS
- <prefix>-unhealthy-hosts    UnHealthyHostCount >= 1 -> SNS
- <prefix>-target-5xx         HTTPCode_Target_5XX_Count >= 5 / 1 min -> SNS
