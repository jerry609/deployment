variable "name" {
  type        = string
  default     = "mega-vpc"
  description = "VPC name prefix"
}

variable "region" {
  type        = string
  description = "GCP region"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "VPC CIDR block"
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "List of CIDRs for public subnets"
}

variable "private_subnet_cidrs" {
  type        = list(string)
  default     = []
  description = "List of CIDRs for private subnets"
}

variable "enable_private_google_access" {
  type        = bool
  default     = true
  description = "Enable Private Google Access for private subnets"
}

variable "create_nat" {
  type        = bool
  default     = true
  description = "Create Cloud NAT for private subnets"
}

variable "allow_ssh" {
  type        = bool
  default     = false
  description = "Allow SSH from the internet"
}

variable "gke_node_tags" {
  type        = list(string)
  default     = ["mega-gke"]
  description = "Network tags applied to GKE nodes"
}

variable "health_check_source_ranges" {
  type        = list(string)
  default     = ["130.211.0.0/22", "35.191.0.0/16"]
  description = "Source ranges for Google health checks"
}
