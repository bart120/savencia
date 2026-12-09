# TP20 - Cloud Run
# Dossier de travail : ~/tf-run
# Usage : terraform apply -var="project_id=inow-gcpform-sXX"

terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

variable "project_id" {
  description = "ID du projet, par exemple inow-gcpform-s01"
  type        = string
}

variable "region" {
  type    = string
  default = "europe-west1"
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# --- Service Cloud Run : chaque modification cree une revision ---
resource "google_cloud_run_v2_service" "hello" {
  name     = "hello-tf"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }

    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      env {
        name  = "COULEUR"
        value = "bleu"
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
        # CPU alloue seulement pendant le traitement des requetes
        cpu_idle = true
      }
    }
  }

  # Toute la charge sur la derniere revision
  traffic {
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
    percent = 100
  }

  # Formation : autoriser terraform destroy
  deletion_protection = false
}

# --- Acces public : role Cloud Run Invoker pour tout le monde ---
resource "google_cloud_run_v2_service_iam_member" "public" {
  name     = google_cloud_run_v2_service.hello.name
  location = google_cloud_run_v2_service.hello.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}

output "url" {
  value = google_cloud_run_v2_service.hello.uri
}
