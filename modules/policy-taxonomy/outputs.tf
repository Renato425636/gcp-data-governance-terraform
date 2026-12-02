output "taxonomy_id" {
  description = "Full resource name of the taxonomy."
  value       = google_data_catalog_taxonomy.this.id
}

output "policy_tags" {
  description = "Policy tag resource name per sensitivity class. Use these in BigQuery schemas (`policyTags.names`)."
  value       = { for name, tag in google_data_catalog_policy_tag.class : name => tag.name }
}

output "data_policies" {
  description = "Data policy id per masked class."
  value       = { for name, p in google_bigquery_datapolicy_data_policy.mask : name => p.data_policy_id }
}
