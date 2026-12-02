variable "project_id" {
  description = "Sandbox project to deploy the example into."
  type        = string
}

variable "region" {
  description = "Default provider region."
  type        = string
  default     = "southamerica-east1"
}

variable "location" {
  description = "Location for keys, taxonomy, datasets and DLP. Must be the same for all of them."
  type        = string
  default     = "southamerica-east1"
}
