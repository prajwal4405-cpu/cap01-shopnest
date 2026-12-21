# STEP 1 (AWS): creates the S3 bucket that stores Terraform remote state.
# Run ONCE with local state:  terraform init && terraform apply
terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "region" { type = string }
variable "learner_id" { type = string }
variable "owner" { type = string }
variable "expiry" { type = string }
variable "env" {
  type    = string
  default = "dev"
}

locals {
  prefix = lower("cap01-${var.learner_id}")
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project  = "RetailCustomerPortal"
      Owner    = var.owner
      Capstone = "CAP01"
      Env      = var.env
      Expiry   = var.expiry
    }
  }
}

data "aws_caller_identity" "me" {}

resource "aws_s3_bucket" "state" {
  bucket        = "${local.prefix}-tfstate-${data.aws_caller_identity.me.account_id}"
  force_destroy = true # lets teardown delete all state versions
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "state_bucket" {
  value = aws_s3_bucket.state.bucket
}
