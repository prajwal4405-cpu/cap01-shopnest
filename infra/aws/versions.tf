terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
  # Values come from backend.hcl  ->  terraform init -backend-config=backend.hcl
  backend "s3" {}
}

provider "aws" {
  region = var.region
  default_tags {
    tags = local.tags # Project, Owner, Capstone, Env, Expiry on EVERY resource
  }
}

data "aws_caller_identity" "me" {}
data "aws_region" "current" {}
