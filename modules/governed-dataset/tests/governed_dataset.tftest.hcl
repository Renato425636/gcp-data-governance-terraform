# Unit tests with a mocked Google provider: no credentials, no cloud calls.
# Run with: terraform -chdir=modules/governed-dataset test

mock_provider "google" {}

variables {
  project_id   = "sandbox-project"
  dataset_id   = "customer_curated"
  description  = "Test dataset"
  location     = "southamerica-east1"
  domain       = "customer"
  owner        = "customer-data-team"
  kms_key_name = "projects/sandbox-project/locations/southamerica-east1/keyRings/kr/cryptoKeys/customer-cmek"
  policy_tags = {
    pii_direct = "projects/sandbox-project/locations/southamerica-east1/taxonomies/1/policyTags/10"
  }
  tables = {
    dim_customer = {
      description = "Customers"
      columns = [
        { name = "customer_id", type = "STRING", mode = "REQUIRED", description = "Key" },
        { name = "cpf", type = "STRING", description = "Taxpayer id", sensitivity = "pii_direct" },
      ]
    }
  }
  deletion_protection = false
}

run "sensitive_columns_get_their_policy_tag" {
  command = plan

  assert {
    condition     = jsondecode(google_bigquery_table.this["dim_customer"].schema)[1].policyTags.names[0] == var.policy_tags["pii_direct"]
    error_message = "The cpf column must carry the pii_direct policy tag."
  }

  assert {
    condition     = !can(jsondecode(google_bigquery_table.this["dim_customer"].schema)[0].policyTags)
    error_message = "Columns without sensitivity must not carry a policy tag."
  }
}

run "dataset_is_encrypted_and_labelled" {
  command = plan

  assert {
    condition     = google_bigquery_dataset.this.default_encryption_configuration[0].kms_key_name == var.kms_key_name
    error_message = "The dataset must use the domain CMEK."
  }

  assert {
    condition     = google_bigquery_dataset.this.labels["data_domain"] == "customer" && google_bigquery_dataset.this.labels["managed_by"] == "terraform"
    error_message = "The dataset must carry domain and managed_by labels."
  }
}

run "tables_inherit_the_cmek" {
  command = plan

  assert {
    condition     = google_bigquery_table.this["dim_customer"].encryption_configuration[0].kms_key_name == var.kms_key_name
    error_message = "Tables must be encrypted with the dataset CMEK."
  }
}

run "individual_users_are_rejected" {
  command = plan

  variables {
    access = { reader = ["user:someone@example.com"] }
  }

  expect_failures = [var.access]
}

run "invalid_dataset_ids_are_rejected" {
  command = plan

  variables {
    dataset_id = "Customer-Curated"
  }

  expect_failures = [var.dataset_id]
}
