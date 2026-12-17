# Terraform >= 1.7. Fournisseurs simulés, sans identifiant ni ressource réelle.
mock_provider "aws" {}
mock_provider "random" {}

variables {
  org_id            = "acme"
  service_key       = "C1"
  node_count        = 2
  availability_zone = "eu-west-3a"
}

run "capacity_without_gpu" {
  command = plan
  assert {
    condition     = length(aws_instance.worker) == 2 && length(aws_instance.gpu_worker) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

# État éphémère de terraform test, fournisseurs simulés exclusivement.
run "simulate_provisioning" {
  command = apply
  assert {
    condition     = length(aws_instance.worker) == 2 && length(aws_instance.gpu_worker) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

run "resize" {
  command = plan
  variables { node_count = 3 }
  assert {
    condition     = length(aws_instance.worker) == 3
    error_message = "Le redimensionnement doit suivre node_count."
  }
}

run "reject_fractional_capacity" {
  command = plan
  variables { node_count = 1.5 }
  expect_failures = [var.node_count]
}

run "reject_negative_capacity" {
  command = plan
  variables { node_count = -1 }
  expect_failures = [var.node_count]
}

run "reject_unrestricted_access" {
  command = plan
  variables { ssh_allowed_cidr = "0.0.0.0/0" }
  expect_failures = [var.ssh_allowed_cidr]
}

run "reject_fractional_gpu_nodes" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", node_count = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_disk" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", model_disk_gb = 100.5 } }
  }
  expect_failures = [var.gpu_pools]
}
