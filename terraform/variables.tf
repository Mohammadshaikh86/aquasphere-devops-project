variable "app_image" {
  description = "Docker image (name:tag) for the telemetry service"
  type        = string
  default     = "aquasphere-telemetry:1.0"
}

variable "replica_count" {
  description = "Number of telemetry pod replicas"
  type        = number
  default     = 3
}

variable "region_label" {
  description = "Simulated deployment region for this environment"
  type        = string
  default     = "south-asia-1"
}
