provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "tf-lab"
      Owner     = var.student_id
      ManagedBy = "Terraform"
    }
  }
}
