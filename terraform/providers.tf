provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [local.account.account_id]

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "terraform"
    }
  }
}
