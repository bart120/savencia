# TP18 - Stockage persistant et pools de noeuds
# Fichier cumulatif (TP16, TP18, TP19) - dossier de travail : ~/tf-gke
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

variable "zone" {
  type    = string
  default = "europe-west1-b"
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# =====================================================================
# TP16 - Cluster GKE Standard
# =====================================================================

# --- Cluster zonal : le plan de controle est gere par Google ---
# Aucun pool par defaut (initial_node_count = 0) : les noeuds sont
# decrits dans une ressource separee, que l'on peut remplacer seule.
resource "google_container_cluster" "std" {
  name     = "gke-std-tf"
  location = var.zone

  initial_node_count = 0

  network    = "default"
  subnetwork = "default"

  release_channel {
    channel = "REGULAR"
  }

  # Backup for GKE (TP19)
  addons_config {
    gke_backup_agent_config {
      enabled = true
    }
  }

  # Formation : autoriser terraform destroy
  deletion_protection = false
}

# --- Pool de noeuds : des VM Compute Engine gerees par GKE ---
resource "google_container_node_pool" "default" {
  name       = "default-pool"
  cluster    = google_container_cluster.std.id
  location   = var.zone
  node_count = 2

  node_config {
    machine_type = "e2-standard-2"
    disk_type    = "pd-balanced"
    disk_size_gb = 30
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

# =====================================================================
# TP18 - Pool de noeuds supplementaire
# =====================================================================

# --- Second pool : 1 noeud, etiquette Kubernetes pool=pool-2 ---
resource "google_container_node_pool" "pool2" {
  name       = "pool-2"
  cluster    = google_container_cluster.std.id
  location   = var.zone
  node_count = 1

  node_config {
    machine_type = "e2-standard-2"
    disk_type    = "pd-balanced"
    disk_size_gb = 30
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
    labels = {
      pool = "pool-2"
    }
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Mise a jour par vagues : 1 noeud en surplus, aucun noeud indisponible
  upgrade_settings {
    strategy        = "SURGE"
    max_surge       = 1
    max_unavailable = 0
  }
}

output "get_credentials" {
  value = "gcloud container clusters get-credentials ${google_container_cluster.std.name} --zone=${var.zone}"
}
