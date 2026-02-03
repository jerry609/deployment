variable "project_id" {
  type        = string
  description = "GCP project id"
}

variable "base_domain" {
  type = string
}

variable "region" {
  type = string
}

variable "zone" {
  type        = string
  description = "GCP zone for zonal resources"
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_schema" {
  type = string
}

variable "gcs_bucket" {
  type        = string
  description = "GCS bucket for object storage"
}

variable "s3_key" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Optional S3-compatible access key (e.g. GCS HMAC)"
}

variable "s3_secret_key" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Optional S3-compatible secret key (e.g. GCS HMAC)"
}

variable "s3_endpoint_url" {
  type        = string
  default     = "https://storage.googleapis.com"
  description = "S3-compatible endpoint URL"
}

variable "rails_master_key" {
  type      = string
  sensitive = true
}

variable "rails_env" {
  type = string
}

variable "ui_env" {
  type = string
}

variable "app_suffix" {
  type = string
}

variable "filestore_capacity_gb" {
  type        = number
  default     = 1024
  description = "Filestore capacity in GB"
}

variable "enable_mysql" {
  type        = bool
  default     = false
  description = "Provision Cloud SQL MySQL"
}
