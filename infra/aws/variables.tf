variable "region" {
  description = "Approved AWS region from your sandbox sheet"
  type        = string
}
variable "learner_id" { type = string }
variable "owner" { type = string }
variable "expiry" {
  description = "Expiry tag value, e.g. 2027-01-31"
  type        = string
}
variable "env" {
  type    = string
  default = "dev"
}

variable "allowed_cidrs" {
  description = "Allow-list (your trainer-issued IPs) in CIDR form, e.g. [\"203.0.113.10/32\"]"
  type        = list(string)
}

variable "app_port" {
  description = "Container port assigned by your trainer (README default 8080)"
  type        = number
  default     = 8080
}
variable "seed" {
  description = "Trainer-issued seed (app env SEED; app default is 1000)"
  type        = string
}
variable "log_format" {
  type    = string
  default = "json"
}
variable "extra_app_env" {
  description = "The 'one setting value assigned by your trainer' + any other README env vars"
  type        = map(string)
  default     = {}
}

variable "container_image" {
  description = "First image to run, e.g. <ecr_url>@sha256:... After that the pipeline deploys."
  type        = string
  default     = ""
}
variable "desired_count" {
  type    = number
  default = 2
}

variable "use_nat_gateway" {
  description = "true = 1 NAT gateway (simpler). false = VPC endpoints ecr.api/ecr.dkr/logs (no internet egress)."
  type        = bool
  default     = true
}

variable "task_role_allow_kms_decrypt" {
  description = "Live-defense switch: set false + force new deployment => app logs KEY_UNAVAILABLE, /health 503"
  type        = bool
  default     = true
}

variable "enable_http_listener" {
  description = "Port 80 listener (allow-listed only) because smoke.sh/idor-test.sh examples use http://$ALB"
  type        = bool
  default     = true
}

variable "alert_email" { type = string }
variable "budget_limit_usd" {
  description = "Budget cap from your sandbox sheet"
  type        = number
}

variable "github_repo" {
  description = "GitHub repo in owner/name form, e.g. my-org/CAP01_learnerId"
  type        = string
}
variable "create_github_oidc_provider" {
  description = "false if token.actions.githubusercontent.com OIDC provider already exists in the account"
  type        = bool
  default     = true
}
