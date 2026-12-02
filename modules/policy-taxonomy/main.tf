/**
 * policy-taxonomy
 *
 * Creates a Data Catalog taxonomy with one policy tag per sensitivity class,
 * a BigQuery data masking policy for each class that should be masked, and the
 * IAM bindings that decide who reads clear text and who reads masked values.
 *
 * Column-level security in BigQuery works like this:
 *   - a column carries a policy tag;
 *   - principals with `datacatalog.categoryFineGrainedReader` on the tag read clear text;
 *   - principals with `bigquerydatapolicy.maskedReader` on the data policy read the masked value;
 *   - everyone else gets an access-denied error on that column.
 */

resource "google_data_catalog_taxonomy" "this" {
  project                = var.project_id
  region                 = var.location
  display_name           = var.taxonomy_name
  description            = var.taxonomy_description
  activated_policy_types = ["FINE_GRAINED_ACCESS_CONTROL"]
}

resource "google_data_catalog_policy_tag" "class" {
  for_each = var.sensitivity_classes

  taxonomy     = google_data_catalog_taxonomy.this.id
  display_name = each.key
  description  = each.value.description
}

locals {
  masked_classes = {
    for name, cls in var.sensitivity_classes : name => cls if cls.masking_rule != null
  }

  # Flatten class -> principals into one map entry per binding so each
  # binding is its own resource (adding a reader never recreates the others).
  clear_text_bindings = merge([
    for name, cls in var.sensitivity_classes : {
      for member in cls.clear_text_readers : "${name}|${member}" => { class = name, member = member }
    }
  ]...)

  masked_bindings = merge([
    for name, cls in local.masked_classes : {
      for member in cls.masked_readers : "${name}|${member}" => { class = name, member = member }
    }
  ]...)
}

resource "google_bigquery_datapolicy_data_policy" "mask" {
  for_each = local.masked_classes

  project          = var.project_id
  location         = var.location
  data_policy_id   = replace(lower("${var.taxonomy_name}_${each.key}_mask"), "/[^a-z0-9_]/", "_")
  policy_tag       = google_data_catalog_policy_tag.class[each.key].name
  data_policy_type = "DATA_MASKING_POLICY"

  data_masking_policy {
    predefined_expression = each.value.masking_rule
  }
}

resource "google_data_catalog_policy_tag_iam_member" "clear_text" {
  for_each = local.clear_text_bindings

  policy_tag = google_data_catalog_policy_tag.class[each.value.class].name
  role       = "roles/datacatalog.categoryFineGrainedReader"
  member     = each.value.member
}

resource "google_bigquery_datapolicy_data_policy_iam_member" "masked" {
  for_each = local.masked_bindings

  project        = var.project_id
  location       = var.location
  data_policy_id = google_bigquery_datapolicy_data_policy.mask[each.value.class].data_policy_id
  role           = "roles/bigquerydatapolicy.maskedReader"
  member         = each.value.member
}
