variable "name" {
  type        = string
  description = "GKE cluster name"
}

variable "region" {
  type        = string
  description = "GCP region"
}

variable "network" {
  type        = string
  description = "VPC self link"
}

variable "subnetwork" {
  type        = string
  description = "Subnetwork self link"
}

variable "cluster_ipv4_cidr_block" {
  type        = string
  default     = "10.4.0.0/14"
  description = "Pod IP range"
}

variable "services_ipv4_cidr_block" {
  type        = string
  default     = "10.8.0.0/20"
  description = "Service IP range"
}

variable "node_machine_type" {
  type        = string
  default     = "e2-standard-4"
  description = "Node machine type"
}

variable "node_count" {
  type        = number
  default     = 2
  description = "Initial node count"
}

variable "node_disk_size_gb" {
  type        = number
  default     = 100
  description = "Node disk size in GB"
}

variable "enable_autoscaling" {
  type        = bool
  default     = true
  description = "Enable node pool autoscaling"
}

variable "min_node_count" {
  type        = number
  default     = 1
  description = "Minimum node count"
}

variable "max_node_count" {
  type        = number
  default     = 5
  description = "Maximum node count"
}

variable "node_tags" {
  type        = list(string)
  default     = ["mega-gke"]
  description = "Network tags applied to GKE nodes"
}

variable "enable_workload_identity" {
  type        = bool
  default     = true
  description = "Enable Workload Identity"
}
