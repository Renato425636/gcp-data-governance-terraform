/**
 * governed-dataset
 *
 * A BigQuery dataset that is governed by default:
 *   - encrypted with a customer-managed key;
 *   - labelled with domain, owner and highest sensitivity, so cost and
 *     compliance reports can group by them;
 *   - access granted to groups by role, never to individual users;
 *   - tables declared from a column list where every sensitive column must
 *     name a sensitivity class, which becomes its policy tag.
 */

locals {
  dataset_roles = {
    reader = "roles/bigquery.dataViewer"
    writer = "roles/bigquery.dataEditor"
    owner  = "roles/bigquery.dataOwner"
  }

  access_bindings = merge([
    for role_name, members in var.access : {
      for m in members : "${role_name}|${m}" => { role = local.dataset_roles[role_name], member = m }
    }
  ]...)

  table_schemas = {
    for table_name, table in var.tables : table_name => [
      for col in table.columns : merge(
        {
          name        = col.name
          type        = col.type
          mode        = col.mode
          description = col.description
        },
        col.sensitivity == null ? {} : {
          policyTags = { names = [var.policy_tags[col.sensitivity]] }
        }
      )
    ]
  }
}

resource "google_bigquery_dataset" "this" {
  project       = var.project_id
  dataset_id    = var.dataset_id
  friendly_name = var.dataset_id
  description   = var.description
  location      = var.location

  default_encryption_configuration {
    kms_key_name = var.kms_key_name
  }

  labels = merge(var.labels, {
    data_domain = var.domain
    data_owner  = var.owner
    sensitivity = var.max_sensitivity
    managed_by  = "terraform"
  })

  delete_contents_on_destroy = false
}

resource "google_bigquery_dataset_iam_member" "access" {
  for_each = local.access_bindings

  project    = var.project_id
  dataset_id = google_bigquery_dataset.this.dataset_id
  role       = each.value.role
  member     = each.value.member
}

resource "google_bigquery_table" "this" {
  for_each = var.tables

  project     = var.project_id
  dataset_id  = google_bigquery_dataset.this.dataset_id
  table_id    = each.key
  description = each.value.description
  schema      = jsonencode(local.table_schemas[each.key])

  dynamic "time_partitioning" {
    for_each = each.value.partition_field == null ? [] : [each.value.partition_field]
    content {
      type  = "DAY"
      field = time_partitioning.value
    }
  }

  clustering = each.value.cluster_fields

  encryption_configuration {
    kms_key_name = var.kms_key_name
  }

  labels = {
    data_domain = var.domain
    managed_by  = "terraform"
  }

  deletion_protection = var.deletion_protection
}
