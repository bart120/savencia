# TP19 - Superviser et sauvegarder GKE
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

# =====================================================================
# TP19 - Backup for GKE
# =====================================================================

# --- Plan de sauvegarde : espace de noms "app", volumes compris ---
resource "google_gke_backup_backup_plan" "app" {
  name     = "bp-app-tf"
  cluster  = google_container_cluster.std.id
  location = var.region

  backup_config {
    include_volume_data = true
    include_secrets     = true
    selected_namespaces {
      namespaces = ["app"]
    }
  }

  # Sauvegarde automatique chaque nuit a 3 h (heure UTC)
  backup_schedule {
    cron_schedule = "0 3 * * *"
  }

  retention_policy {
    backup_retain_days      = 7
    backup_delete_lock_days = 0
  }

  depends_on = [google_container_node_pool.default]
}

# --- Plan de restauration : remplace l'espace de noms "app" ---
resource "google_gke_backup_restore_plan" "app" {
  name        = "rp-app-tf"
  location    = var.region
  backup_plan = google_gke_backup_backup_plan.app.id
  cluster     = google_container_cluster.std.id

  restore_config {
    selected_namespaces {
      namespaces = ["app"]
    }
    namespaced_resource_restore_mode = "DELETE_AND_RESTORE"
    volume_data_restore_policy       = "RESTORE_VOLUME_DATA_FROM_BACKUP"
    cluster_resource_restore_scope {
      no_group_kinds = true
    }
  }
}

output "get_credentials" {
  value = "gcloud container clusters get-credentials ${google_container_cluster.std.name} --zone=${var.zone}"
}
