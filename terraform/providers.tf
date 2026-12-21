# Un seul provider pour deux cibles :
# - use_localstack = true  : tout pointe vers LocalStack (dev local, 0 euro)
# - use_localstack = false : vrai compte AWS (démo courte puis terraform destroy)
provider "aws" {
  region = var.aws_region

  s3_use_path_style           = var.use_localstack
  skip_credentials_validation = var.use_localstack
  skip_metadata_api_check     = var.use_localstack
  skip_requesting_account_id  = var.use_localstack

  endpoints {
    s3  = var.use_localstack ? var.localstack_endpoint : null
    iam = var.use_localstack ? var.localstack_endpoint : null
    sts = var.use_localstack ? var.localstack_endpoint : null
  }

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
