output "inspect_template" {
  description = "Inspect template resource name."
  value       = google_data_loss_prevention_inspect_template.this.id
}

output "job_triggers" {
  description = "Job trigger resource name per scanned table."
  value       = { for k, t in google_data_loss_prevention_job_trigger.table : k => t.id }
}
