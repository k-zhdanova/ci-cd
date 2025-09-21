terraform {
  backend "s3" {
    bucket         = "<YOUR_UNIQUE_BUCKET>"
    key            = "final-project/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
