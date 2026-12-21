variable "subscription_id" { type = string }
variable "location" {
  description = "Approved Azure region"
  type        = string
}
variable "learner_id" { type = string }
variable "owner" { type = string }
variable "expiry" { type = string }
variable "env" {
  type    = string
  default = "dev"
}

variable "create_resource_group" {
  description = "false = use the resource group your trainer already gave you"
  type        = bool
  default     = true
}
variable "existing_resource_group_name" {
  type    = string
  default = ""
}

variable "allowed_cidrs" {
  description = "Allow-list for the app (HTTP/HTTPS), e.g. [\"203.0.113.10/32\"]"
  type        = list(string)
}
variable "admin_cidr" {
  description = "Your admin IP for SSH, e.g. 203.0.113.10/32"
  type        = string
}

variable "app_port" {
  description = "Container port assigned by trainer"
  type        = number
  default     = 8080
}
variable "log_format" {
  type    = string
  default = "json"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}
variable "admin_username" {
  type    = string
  default = "azureuser"
}
variable "ssh_public_key" {
  description = "Contents of your ~/.ssh/id_rsa.pub (public key only)"
  type        = string
}

variable "signing_secret_name" {
  type    = string
  default = "signing-key"
}
variable "purge_key_vault_on_destroy" {
  description = "Follow trainer policy for Key Vault purge"
  type        = bool
  default     = true
}

variable "alert_email" { type = string }
variable "budget_amount" {
  description = "Budget cap (in your billing currency)"
  type        = number
}

variable "github_repo" {
  description = "owner/name of the GitHub repo"
  type        = string
}
