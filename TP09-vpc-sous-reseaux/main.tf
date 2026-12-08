# TP09 - VPC personnalise et sous-reseaux
# Fichier cumulatif (TP09 a TP09) - dossier de travail : ~/tf-infra
# Usage : terraform apply -var="project_id=inow-gcpform-sXX"

terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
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

variable "region_app" {
  description = "Seconde region, pour montrer qu'un VPC est global"
  type        = string
  default     = "europe-west9"
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# =====================================================================
# TP09 - VPC personnalise et sous-reseaux
# =====================================================================

# --- Reseau VPC en mode personnalise (aucun sous-reseau automatique) ---
resource "google_compute_network" "vpc" {
  name                    = "vpc-formation-tf"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

# --- Sous-reseaux : regionaux, dans le meme VPC global ---
resource "google_compute_subnetwork" "web" {
  name                     = "subnet-web-tf"
  region                   = var.region
  network                  = google_compute_network.vpc.id
  ip_cidr_range            = "10.10.1.0/24"
  private_ip_google_access = true
}

resource "google_compute_subnetwork" "app" {
  name          = "subnet-app-tf"
  region        = var.region_app
  network       = google_compute_network.vpc.id
  ip_cidr_range = "10.10.2.0/24"
}

# --- Pare-feu : trafic interne au VPC ---
resource "google_compute_firewall" "allow_internal" {
  name          = "vpc-formation-tf-allow-internal"
  network       = google_compute_network.vpc.id
  direction     = "INGRESS"
  priority      = 1000
  source_ranges = ["10.10.0.0/16"]

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }
}

# --- Pare-feu : SSH via Identity-Aware Proxy, avec journalisation ---
resource "google_compute_firewall" "allow_ssh_iap" {
  name          = "vpc-formation-tf-allow-ssh-iap"
  network       = google_compute_network.vpc.id
  direction     = "INGRESS"
  priority      = 1000
  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

output "vpc" {
  value = google_compute_network.vpc.name
}
