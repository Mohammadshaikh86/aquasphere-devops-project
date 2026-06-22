resource "kubernetes_deployment" "telemetry" {
  metadata {
    name      = "telemetry-deployment"
    namespace = kubernetes_namespace.aquasphere.metadata[0].name
    labels = {
      app = "aquasphere-telemetry"
    }
  }

  spec {
    replicas = var.replica_count

    selector {
      match_labels = {
        app = "aquasphere-telemetry"
      }
    }

    template {
      metadata {
        labels = {
          app = "aquasphere-telemetry"
        }
      }

      spec {
        container {
          name  = "telemetry"
          image = var.app_image

          port {
            container_port = 5000
          }

          env {
            name  = "REGION"
            value = var.region_label
          }

          resources {
            requests = {
              cpu    = "100m"
              memory = "64Mi"
            }
            limits = {
              cpu    = "250m"
              memory = "128Mi"
            }
          }

          readiness_probe {
            http_get {
              path = "/health"
              port = 5000
            }
            initial_delay_seconds = 3
            period_seconds         = 5
          }

          liveness_probe {
            http_get {
              path = "/health"
              port = 5000
            }
            initial_delay_seconds = 5
            period_seconds         = 10
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "telemetry" {
  metadata {
    name      = "telemetry-service"
    namespace = kubernetes_namespace.aquasphere.metadata[0].name
  }

  spec {
    type = "LoadBalancer"

    selector = {
      app = "aquasphere-telemetry"
    }

    port {
      name        = "http"
      port        = 80
      target_port = 5000
    }
  }
}
