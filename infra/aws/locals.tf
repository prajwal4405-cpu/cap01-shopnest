locals {
  prefix = lower("cap01-${var.learner_id}") # Name prefix: cap01-<learnerId>
  tags = {
    Project  = "RetailCustomerPortal"
    Owner    = var.owner
    Capstone = "CAP01"
    Env      = var.env
    Expiry   = var.expiry
  }
  account_id   = data.aws_caller_identity.me.account_id
  signing_key  = "secrets/signing.key"
  image        = var.container_image != "" ? var.container_image : "${aws_ecr_repository.app.repository_url}:bootstrap"
  log_group    = "/ecs/${local.prefix}"
  image_digest = length(split("@", local.image)) > 1 ? split("@", local.image)[1] : "unknown"
  vpc_cidr     = "10.10.0.0/16"
}
