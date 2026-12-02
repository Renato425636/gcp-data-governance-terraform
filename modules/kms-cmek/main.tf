/**
 * kms-cmek
 *
 * A key ring and one customer-managed encryption key (CMEK) per data domain,
 * rotated automatically, with the BigQuery service agent allowed to use it.
 * Keeping one key per domain means a domain can be crypto-shredded or have its
 * access revoked without touching the others.
 */

data "google_bigquery_default_service_account" "bq" {
  project = var.project_id
}

resource "google_kms_key_ring" "this" {
  project  = var.project_id
  name     = var.key_ring_name
  location = var.location
}

resource "google_kms_crypto_key" "domain" {
  for_each = toset(var.domains)

  name            = "${each.key}-cmek"
  key_ring        = google_kms_key_ring.this.id
  rotation_period = var.rotation_period
  purpose         = "ENCRYPT_DECRYPT"

  version_template {
    algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
    protection_level = var.protection_level
  }

  labels = {
    data_domain = each.key
    managed_by  = "terraform"
  }

  # Destroying a key makes every table encrypted with it unreadable.
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_kms_crypto_key_iam_member" "bigquery_agent" {
  for_each = google_kms_crypto_key.domain

  crypto_key_id = each.value.id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:${data.google_bigquery_default_service_account.bq.email}"
}
