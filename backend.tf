
terraform {
  backend "s3" {
    bucket               = "demo-bucket-vk-18"
    key                  = "ecs-platform/terraform.tfstate"
    workspace_key_prefix = "environments"
    region               = "ap-southeast-2"
    encrypt              = true
    use_lockfile         = true
  }
}
