/**
 * Example: a governed "customer" domain.
 *
 * Everything here is synthetic: project, groups and tables are placeholders.
 * The flow mirrors how a data platform team would onboard a new domain:
 *   1. a CMEK per domain,
 *   2. a sensitivity taxonomy shared by all domains,
 *   3. a curated dataset whose sensitive columns carry policy tags,
 *   4. a scheduled DLP scan that catches personal data nobody tagged.
 */

provider "google" {
  project = var.project_id
  region  = var.region
}

module "keys" {
  source = "../../modules/kms-cmek"

  project_id    = var.project_id
  location      = var.location
  key_ring_name = "data-platform"
  domains       = ["customer", "governance"]
}

module "taxonomy" {
  source = "../../modules/policy-taxonomy"

  project_id    = var.project_id
  location      = var.location
  taxonomy_name = "data-sensitivity"

  sensitivity_classes = {
    # Direct identifiers: hashed for analysts, clear text only for the support service.
    pii_direct = {
      description        = "Directly identifies a person: CPF, full name, e-mail, phone."
      masking_rule       = "SHA256"
      clear_text_readers = ["serviceAccount:customer-support@${var.project_id}.iam.gserviceaccount.com"]
      masked_readers     = ["group:analytics@example.com"]
    }
    # Contact data analysts may see partially.
    pii_contact = {
      description        = "Contact fields useful in partial form."
      masking_rule       = "LAST_FOUR_CHARACTERS"
      clear_text_readers = ["group:crm-ops@example.com"]
      masked_readers     = ["group:analytics@example.com"]
    }
    # Financial data: no masked reader, deny by default.
    financial = {
      description        = "Income, credit limit, balances."
      clear_text_readers = ["group:risk@example.com"]
    }
  }
}

module "customer_curated" {
  source = "../../modules/governed-dataset"

  project_id      = var.project_id
  dataset_id      = "customer_curated"
  description     = "Curated customer entities for analytics and CRM."
  location        = var.location
  domain          = "customer"
  owner           = "customer-data-team"
  max_sensitivity = "pii_direct"
  kms_key_name    = module.keys.keys["customer"]
  policy_tags     = module.taxonomy.policy_tags

  access = {
    reader = ["group:analytics@example.com", "group:crm-ops@example.com"]
    writer = ["serviceAccount:dbt-runner@${var.project_id}.iam.gserviceaccount.com"]
  }

  tables = {
    dim_customer = {
      description     = "One row per customer, latest state."
      partition_field = "updated_at"
      cluster_fields  = ["state"]
      columns = [
        { name = "customer_id", type = "STRING", mode = "REQUIRED", description = "Surrogate key." },
        { name = "cpf", type = "STRING", description = "Brazilian taxpayer id.", sensitivity = "pii_direct" },
        { name = "full_name", type = "STRING", description = "Customer full name.", sensitivity = "pii_direct" },
        { name = "email", type = "STRING", description = "Primary e-mail.", sensitivity = "pii_direct" },
        { name = "phone", type = "STRING", description = "Mobile phone.", sensitivity = "pii_contact" },
        { name = "state", type = "STRING", description = "Brazilian state (UF)." },
        { name = "credit_limit", type = "NUMERIC", description = "Approved credit limit in BRL.", sensitivity = "financial" },
        { name = "updated_at", type = "TIMESTAMP", mode = "REQUIRED", description = "Last change." },
      ]
    }
  }

}

module "governance_findings" {
  source = "../../modules/governed-dataset"

  project_id   = var.project_id
  dataset_id   = "governance_findings"
  description  = "DLP findings and governance audit tables."
  location     = var.location
  domain       = "governance"
  owner        = "data-platform-team"
  kms_key_name = module.keys.keys["governance"]

  access = {
    reader = ["group:data-governance@example.com"]
  }

}

module "pii_scan" {
  source = "../../modules/dlp-scanning"

  project_id          = var.project_id
  location            = var.location
  findings_dataset_id = module.governance_findings.dataset_id

  tables_to_scan = {
    dim_customer = { dataset_id = module.customer_curated.dataset_id, table_id = "dim_customer" }
  }
}
