variable "project_id" {
  description = "Project that owns the key ring."
  type        = string
}

variable "location" {
  description = "Key ring location. Use the same location as the BigQuery datasets the keys protect."
  type        = string
}

variable "key_ring_name" {
  description = "Key ring name. Key rings cannot be deleted, so pick a stable name."
  type        = string
}

variable "domains" {
  description = "Data domains that each get their own key (for example [\"customer\", \"billing\"])."
  type        = list(string)

  validation {
    condition     = alltrue([for d in var.domains : can(regex("^[a-z][a-z0-9-]{1,40}$", d))])
    error_message = "Domain names must be lowercase letters, digits and hyphens."
  }
}

variable "rotation_period" {
  description = "Automatic rotation period in seconds, suffixed with s. Default is 90 days."
  type        = string
  default     = "7776000s"
}

variable "protection_level" {
  description = "SOFTWARE or HSM."
  type        = string
  default     = "SOFTWARE"

  validation {
    condition     = contains(["SOFTWARE", "HSM"], var.protection_level)
    error_message = "protection_level must be SOFTWARE or HSM."
  }
}
