variable "project_id" {
  description = "Project that owns the dataset."
  type        = string
}

variable "dataset_id" {
  description = "Dataset id, for example `customer_curated`."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]*$", var.dataset_id)) && length(var.dataset_id) <= 1024
    error_message = "dataset_id must be lowercase snake_case."
  }
}

variable "description" {
  description = "What the dataset holds and who consumes it."
  type        = string
}

variable "location" {
  description = "Dataset location. Must match the taxonomy and key location."
  type        = string
}

variable "domain" {
  description = "Data domain label (for example `customer`)."
  type        = string
}

variable "owner" {
  description = "Owning team label, lowercase with hyphens (labels cannot contain @)."
  type        = string
}

variable "max_sensitivity" {
  description = "Highest sensitivity class present in the dataset, used as a label."
  type        = string
  default     = "internal"
}

variable "kms_key_name" {
  description = "CMEK used for the dataset and its tables (output `keys` of kms-cmek)."
  type        = string
}

variable "policy_tags" {
  description = "Policy tag name per sensitivity class (output `policy_tags` of policy-taxonomy)."
  type        = map(string)
  default     = {}
}

variable "access" {
  description = "Principals per dataset role. Keys: reader, writer, owner. Prefer groups."
  type = object({
    reader = optional(list(string), [])
    writer = optional(list(string), [])
    owner  = optional(list(string), [])
  })
  default = {}

  validation {
    condition = alltrue([
      for m in concat(var.access.reader, var.access.writer, var.access.owner) :
      !startswith(m, "user:")
    ])
    error_message = "Grant dataset access to groups or service accounts, not to individual users."
  }
}

variable "tables" {
  description = "Tables to create. Every column with a `sensitivity` gets that class's policy tag."
  type = map(object({
    description     = string
    partition_field = optional(string)
    cluster_fields  = optional(list(string))
    columns = list(object({
      name        = string
      type        = string
      mode        = optional(string, "NULLABLE")
      description = string
      sensitivity = optional(string)
    }))
  }))
  default = {}
}

variable "labels" {
  description = "Extra labels for the dataset."
  type        = map(string)
  default     = {}
}

variable "deletion_protection" {
  description = "Block `terraform destroy` on tables."
  type        = bool
  default     = true
}
