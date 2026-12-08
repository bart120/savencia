# TP10 - VM privee et Cloud NAT
# Fichier cumulatif (TP09 a TP10) - dossier de travail : ~/tf-infra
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

# =====================================================================
# TP10 - VM privee et Cloud NAT
# =====================================================================

# --- API Identity-Aware Proxy (SSH sans IP externe) ---
resource "google_project_service" "iap" {
  service            = "iap.googleapis.com"
  disable_on_destroy = false
}

# --- Cloud Router + Cloud NAT : sortie Internet sans IP externe ---
resource "google_compute_router" "router" {
  name    = "router-eu-tf"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = "nat-eu-tf"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.web.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ALL"
  }
}

# --- VM sans IP externe ---
resource "google_compute_instance" "vm_prive" {
  name                      = "vm-prive-tf"
  machine_type              = "e2-small"
  zone                      = var.zone
  allow_stopping_for_update = true
  labels = {
    env   = "formation"
    outil = "terraform"
  }

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
      type  = "pd-balanced"
    }
  }

  # Pas de bloc access_config : aucune IP externe
  network_interface {
    subnetwork = google_compute_subnetwork.web.id
  }

  service_account {
    scopes = ["cloud-platform"]
  }

  # nginx + Ops Agent (l'agent sert a la supervision, TP14)
  metadata = {
    startup-script = <<-EOT
      #!/bin/bash
      if ! command -v nginx >/dev/null; then
        apt-get update
        apt-get install -y nginx
        echo "Bonjour depuis $(hostname)" > /var/www/html/index.html
      fi
      if ! systemctl list-unit-files | grep -q google-cloud-ops-agent; then
        curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
        bash add-google-cloud-ops-agent-repo.sh --also-install
      fi
    EOT
  }

  # Les disques de donnees sont attaches par une ressource separee (TP13)
  lifecycle {
    ignore_changes = [attached_disk]
  }

  # Le script de demarrage a besoin de la NAT pour telecharger les paquets
  depends_on = [google_compute_router_nat.nat]
}

output "ssh_vm_prive" {
  value = "gcloud compute ssh vm-prive-tf --zone=${var.zone} --tunnel-through-iap"
}
