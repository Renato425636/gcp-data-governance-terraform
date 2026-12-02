output "dataset_id" {
  description = "Dataset id."
  value       = google_bigquery_dataset.this.dataset_id
}

output "table_ids" {
  description = "Fully qualified table ids."
  value       = { for k, t in google_bigquery_table.this : k => "${t.project}.${t.dataset_id}.${t.table_id}" }
}

output "tagged_columns" {
  description = "Columns that carry a policy tag, per table. Useful for audit reports."
  value = {
    for table_name, table in var.tables : table_name => [
      for col in table.columns : "${col.name}:${col.sensitivity}" if col.sensitivity != null
    ]
  }
}
