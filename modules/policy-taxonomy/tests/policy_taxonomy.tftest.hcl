# Unit tests with a mocked Google provider.
# Run with: terraform -chdir=modules/policy-taxonomy test

mock_provider "google" {}

variables {
  project_id    = "sandbox-project"
  location      = "southamerica-east1"
  taxonomy_name = "data-sensitivity"
  sensitivity_classes = {
    pii_direct = {
      description        = "Direct identifiers"
      masking_rule       = "SHA256"
      clear_text_readers = ["serviceAccount:support@sandbox-project.iam.gserviceaccount.com"]
      masked_readers     = ["group:analytics@example.com"]
    }
    financial = {
      description        = "Financial data"
      clear_text_readers = ["group:risk@example.com"]
      masked_readers     = ["group:analytics@example.com"]
    }
  }
}

run "one_policy_tag_per_class" {
  command = plan

  assert {
    condition     = length(google_data_catalog_policy_tag.class) == 2
    error_message = "Expected one policy tag per sensitivity class."
  }
}

run "only_masked_classes_get_a_data_policy" {
  command = plan

  assert {
    condition     = keys(google_bigquery_datapolicy_data_policy.mask) == ["pii_direct"]
    error_message = "A class with no masking rule must deny, not mask."
  }

  assert {
    condition     = google_bigquery_datapolicy_data_policy.mask["pii_direct"].data_masking_policy[0].predefined_expression == "SHA256"
    error_message = "pii_direct must be masked with SHA256."
  }
}

run "masked_readers_are_ignored_for_deny_classes" {
  command = plan

  assert {
    condition     = length(google_bigquery_datapolicy_data_policy_iam_member.masked) == 1
    error_message = "Masked-reader bindings must exist only for classes that are masked."
  }
}

run "unknown_masking_rule_is_rejected" {
  command = plan

  variables {
    sensitivity_classes = {
      bad = { description = "x", masking_rule = "ROT13" }
    }
  }

  expect_failures = [var.sensitivity_classes]
}

run "principals_need_a_type_prefix" {
  command = plan

  variables {
    sensitivity_classes = {
      bad = { description = "x", clear_text_readers = ["analytics@example.com"] }
    }
  }

  expect_failures = [var.sensitivity_classes]
}
