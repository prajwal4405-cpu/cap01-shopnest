resource "aws_ecr_repository" "app" {
  name                 = "${local.prefix}-shopnest"
  image_tag_mutability = "IMMUTABLE" # required: immutable tags
  force_delete         = true        # teardown removes images too

  image_scanning_configuration {
    scan_on_push = true # required: scan on push
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep last 15 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 15
      }
      action = { type = "expire" }
    }]
  })
}
