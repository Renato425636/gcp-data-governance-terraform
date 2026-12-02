output "key_ring_id" {
  description = "Key ring resource id."
  value       = google_kms_key_ring.this.id
}

output "keys" {
  description = "Crypto key id per domain. Pass to governed-dataset as kms_key_name."
  value       = { for d, k in google_kms_crypto_key.domain : d => k.id }
}

output "bigquery_service_agent" {
  description = "BigQuery service agent granted encrypt/decrypt on the keys."
  value       = data.google_bigquery_default_service_account.bq.email
}
