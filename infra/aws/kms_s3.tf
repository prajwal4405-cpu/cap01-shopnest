# Customer-managed KMS key
resource "aws_kms_key" "app" {
  description             = "${local.prefix} signing-key CMK"
  enable_key_rotation     = true
  deletion_window_in_days = 7 # follow trainer policy for KMS deletion
}

resource "aws_kms_alias" "app" {
  name          = "alias/${local.prefix}-signing"
  target_key_id = aws_kms_key.app.key_id
}

# Secrets bucket: SSE-KMS default, Block Public Access, versioning
resource "aws_s3_bucket" "secrets" {
  bucket        = "${local.prefix}-secrets-${local.account_id}"
  force_destroy = true # deletes ALL object versions on terraform destroy
}

resource "aws_s3_bucket_versioning" "secrets" {
  bucket = aws_s3_bucket.secrets.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "secrets" {
  bucket = aws_s3_bucket.secrets.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.app.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "secrets" {
  bucket                  = aws_s3_bucket.secrets.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "secrets_tls_only" {
  bucket = aws_s3_bucket.secrets.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.secrets.arn, "${aws_s3_bucket.secrets.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.secrets]
}

# NOTE: the signing key itself is NOT created by Terraform (it would land in tfstate).
# Upload it with scripts/upload-signing-key-aws.sh (aws s3 cp --sse aws:kms --sse-kms-key-id <CMK>).
