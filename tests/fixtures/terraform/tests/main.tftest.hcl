run "dev_defaults" {
  command = plan

  variables {
    name = "checkout"
  }

  assert {
    condition     = output.replicas == 1
    error_message = "dev should run one replica"
  }

  assert {
    condition     = output.labels["app.kubernetes.io/name"] == "checkout"
    error_message = "name label not set"
  }
}

run "prod_replicas" {
  command = plan

  variables {
    name        = "checkout"
    environment = "prod"
  }

  assert {
    condition     = output.replicas == 3
    error_message = "prod should run three replicas"
  }
}

run "rejects_bad_name" {
  command = plan

  variables {
    name = "Not_Valid"
  }

  expect_failures = [var.name]
}
