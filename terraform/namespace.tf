resource "kubernetes_namespace" "aquasphere" {
  metadata {
    name = "aquasphere"
    labels = {
      project = "aquasphere"
    }
  }
}
