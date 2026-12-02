variable "project_id" {
  description = "Project that runs the scans and owns the findings dataset."
  type        = string
}

variable "location" {
  description = "DLP location, for example `us` or `southamerica-east1`."
  type        = string
}

variable "template_name" {
  description = "Inspect template display name."
  type        = string
  default     = "governed-datasets-pii"
}

variable "info_types" {
  description = "DLP info types to detect."
  type        = list(string)
  default     = ["BRAZIL_CPF_NUMBER", "BRAZIL_CNPJ_NUMBER", "EMAIL_ADDRESS", "PHONE_NUMBER", "CREDIT_CARD_NUMBER"]
}

variable "min_likelihood" {
  description = "Lowest likelihood reported."
  type        = string
  default     = "LIKELY"

  validation {
    condition     = contains(["VERY_UNLIKELY", "UNLIKELY", "POSSIBLE", "LIKELY", "VERY_LIKELY"], var.min_likelihood)
    error_message = "min_likelihood must be a DLP likelihood value."
  }
}

variable "tables_to_scan" {
  description = "Tables to scan, keyed by a short name."
  type = map(object({
    dataset_id = string
    table_id   = string
  }))
  default = {}
}

variable "findings_dataset_id" {
  description = "Dataset that receives the `dlp_findings` table."
  type        = string
}

variable "scan_every" {
  description = "Scan period in seconds, suffixed with s. Default is daily."
  type        = string
  default     = "86400s"
}

variable "sample_percent" {
  description = "Percent of rows sampled per scan (1-100). Lower is cheaper."
  type        = number
  default     = 10

  validation {
    condition     = var.sample_percent >= 1 && var.sample_percent <= 100
    error_message = "sample_percent must be between 1 and 100."
  }
}
