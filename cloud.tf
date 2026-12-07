terraform {
  cloud {
    organization = "example-org-2d7f21"

    workspaces {
      name = "demo-ec2-recovery"
    }
  }

  required_version = ">= 1.1.2"
}
