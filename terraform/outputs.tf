output "namespace" {
  value = kubernetes_namespace.aquasphere.metadata[0].name
}

output "service_name" {
  value = kubernetes_service.telemetry.metadata[0].name
}

output "replica_count" {
  value = var.replica_count
}
