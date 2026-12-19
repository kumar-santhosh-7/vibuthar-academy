data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

locals {
  # One workspace per AWS account; `terraform workspace select <name>` picks the
  # row. The provider refuses credentials for any other account.
  #   default        -> profile vibuthar       (649058762344)
  #   moovi-vibuthar -> profile moovi-vibuthar (777910569572)
  accounts = {
    default = {
      account_id          = "649058762344"
      acm_certificate_arn = "arn:aws:acm:ap-south-1:649058762344:certificate/4bc77334-0ca0-4ead-9ea8-b5d7ffa56a16"
      api_domain_name     = "api.vibutharacademy.online"
    }
    moovi-vibuthar = {
      account_id          = "777910569572"
      acm_certificate_arn = "arn:aws:acm:ap-south-1:777910569572:certificate/a0dcda0e-14ad-40f7-9b4f-f4e907779008"
      api_domain_name     = "api.vibutharacademy.online"
    }
  }
  account = local.accounts[terraform.workspace]

  acm_certificate_arn = var.acm_certificate_arn != null ? var.acm_certificate_arn : local.account.acm_certificate_arn
  api_domain_name     = var.api_domain_name != null ? var.api_domain_name : local.account.api_domain_name

  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  name = var.project_name

  public_subnet_cidrs  = [cidrsubnet(var.vpc_cidr, 8, 0), cidrsubnet(var.vpc_cidr, 8, 1)]
  private_subnet_cidrs = [cidrsubnet(var.vpc_cidr, 8, 10), cidrsubnet(var.vpc_cidr, 8, 11)]

  enable_https  = local.acm_certificate_arn != ""
  redirect_http = local.enable_https && var.redirect_http_to_https

  db_username = var.create_rds ? var.db_username : var.existing_db_username
  db_password = var.create_rds ? one(random_password.db[*].result) : var.existing_db_password
  db_url = var.create_rds ? format(
    "jdbc:mysql://%s:3306/%s?useSSL=true&serverTimezone=Asia/Kolkata",
    one(aws_db_instance.app[*].address),
    var.db_name
  ) : var.existing_db_url
}
