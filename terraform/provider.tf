terraform {
  required_version = ">= 1.5.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.31"
    }
  }
}

# Points Terraform at whatever cluster your local kubeconfig is currently
# set to (Docker Desktop's built-in Kubernetes, in our case). In a real
# AWS/Azure/GCP deployment, this provider block would instead point at an
# EKS / AKS / GKE cluster created by additional Terraform resources
# (see terraform/aws-appendix.tf for that reference design).
provider "kubernetes" {
  config_path = "~/.kube/config"
}
