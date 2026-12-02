output "policy_tags" {
  description = "Policy tag per sensitivity class."
  value       = module.taxonomy.policy_tags
}

output "tagged_columns" {
  description = "Columns protected by a policy tag."
  value       = module.customer_curated.tagged_columns
}

output "dlp_triggers" {
  description = "Scheduled DLP scans."
  value       = module.pii_scan.job_triggers
}
