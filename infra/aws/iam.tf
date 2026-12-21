data "aws_iam_policy_document" "ecs_tasks_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# 1) Task EXECUTION role: ECR pull + write logs (used by ECS agent, not the app)
resource "aws_iam_role" "execution" {
  name               = "${local.prefix}-ecs-exec-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# 2) Task role: ONLY the S3 signing-key object + kms:Decrypt on the CMK
data "aws_iam_policy_document" "task" {
  statement {
    sid       = "ReadSigningKeyOnly"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.secrets.arn}/${local.signing_key}"]
  }

  dynamic "statement" {
    for_each = var.task_role_allow_kms_decrypt ? [1] : []
    content {
      sid       = "DecryptWithCmkOnly"
      actions   = ["kms:Decrypt"]
      resources = [aws_kms_key.app.arn]
    }
  }
}

resource "aws_iam_role" "task" {
  name               = "${local.prefix}-ecs-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

resource "aws_iam_role_policy" "task" {
  name   = "signing-key-read"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.task.json
}

# 3) Deny-test identity for negative tests: s3:GetObject but NO kms:Decrypt -> AccessDenied
data "aws_iam_policy_document" "deny_test_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }
}

resource "aws_iam_role" "deny_test" {
  name               = "${local.prefix}-deny-test-role"
  assume_role_policy = data.aws_iam_policy_document.deny_test_trust.json
}

resource "aws_iam_role_policy" "deny_test" {
  name = "s3-read-no-kms"
  role = aws_iam_role.deny_test.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "${aws_s3_bucket.secrets.arn}/*"
    }]
  })
}
