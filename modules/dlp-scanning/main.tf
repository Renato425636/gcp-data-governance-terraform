/**
 * dlp-scanning
 *
 * Finds personal data that was never tagged. An inspect template lists the
 * info types to look for (Brazilian CPF and CNPJ by default, plus e-mail and
 * phone), and a job trigger scans each table on a schedule and writes the
 * findings to a BigQuery table. A finding on a column with no policy tag is a
 * governance gap: either tag the column or explain why it is safe.
 */

resource "google_data_loss_prevention_inspect_template" "this" {
  parent       = "projects/${var.project_id}/locations/${var.location}"
  display_name = var.template_name
  description  = "Personal data info types scanned in governed datasets."

  inspect_config {
    min_likelihood = var.min_likelihood
    include_quote  = false

    dynamic "info_types" {
      for_each = var.info_types
      content {
        name = info_types.value
      }
    }

    limits {
      max_findings_per_request = 0
      max_findings_per_item    = 0
    }
  }
}

resource "google_data_loss_prevention_job_trigger" "table" {
  for_each = var.tables_to_scan

  parent       = "projects/${var.project_id}/locations/${var.location}"
  display_name = "scan-${each.key}"
  description  = "Scheduled PII scan of ${each.value.dataset_id}.${each.value.table_id}."

  triggers {
    schedule {
      recurrence_period_duration = var.scan_every
    }
  }

  inspect_job {
    inspect_template_name = google_data_loss_prevention_inspect_template.this.id

    storage_config {
      big_query_options {
        table_reference {
          project_id = var.project_id
          dataset_id = each.value.dataset_id
          table_id   = each.value.table_id
        }
        rows_limit_percent = var.sample_percent
        sample_method      = "RANDOM_START"
      }
    }

    actions {
      save_findings {
        output_config {
          table {
            project_id = var.project_id
            dataset_id = var.findings_dataset_id
            table_id   = "dlp_findings"
          }
        }
      }
    }
  }
}
