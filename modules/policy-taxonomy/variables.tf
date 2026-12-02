variable "project_id" {
  description = "Project that owns the taxonomy and the data policies."
  type        = string
}

variable "location" {
  description = "Taxonomy and data policy location. Must match the BigQuery datasets that use the tags (for example `us` or `southamerica-east1`)."
  type        = string
}

variable "taxonomy_name" {
  description = "Display name of the taxonomy, unique per project and location."
  type        = string
}

variable "taxonomy_description" {
  description = "What the taxonomy classifies."
  type        = string
  default     = "Column sensitivity classes for BigQuery column-level security."
}

variable "sensitivity_classes" {
  description = <<-EOT
    One entry per sensitivity class. Key = policy tag display name.
    - masking_rule: BigQuery predefined masking expression, or null to deny instead of mask.
      Common values: SHA256, ALWAYS_NULL, DEFAULT_MASKING_VALUE, LAST_FOUR_CHARACTERS, EMAIL_MASK.
    - clear_text_readers: principals that read the original value (user:, group:, serviceAccount:).
    - masked_readers: principals that read the masked value. Ignored when masking_rule is null.
  EOT
  type = map(object({
    description        = string
    masking_rule       = optional(string)
    clear_text_readers = optional(list(string), [])
    masked_readers     = optional(list(string), [])
  }))

  validation {
    condition = alltrue([
      for cls in values(var.sensitivity_classes) :
      cls.masking_rule == null || contains([
        "SHA256", "ALWAYS_NULL", "DEFAULT_MASKING_VALUE",
        "LAST_FOUR_CHARACTERS", "FIRST_FOUR_CHARACTERS", "EMAIL_MASK", "DATE_YEAR_MASK",
      ], cls.masking_rule)
    ])
    error_message = "masking_rule must be null or a BigQuery predefined masking expression."
  }

  validation {
    condition = alltrue(flatten([
      for cls in values(var.sensitivity_classes) : [
        for m in concat(cls.clear_text_readers, cls.masked_readers) :
        can(regex("^(user|group|serviceAccount|domain):", m))
      ]
    ]))
    error_message = "Readers must be IAM principals prefixed with user:, group:, serviceAccount: or domain:."
  }
}
