terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Remote state is strongly recommended for real use. Uncomment and fill in
  # after creating the state bucket (itself best managed by a separate,
  # bootstrapped stack, not this one).
  #
  # backend "s3" {
  #   bucket         = "my-tfstate-bucket"
  #   key            = "data-infra/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "my-tfstate-locks"
  #   encrypt        = true
  # }
}
