# TP02 - Verifier la VM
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

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# --- Pare-feu : acces HTTP (equivalent de la case "Autoriser le trafic HTTP") ---
resource "google_compute_firewall" "allow_http" {
  name          = "allow-http-tf"
  network       = "default"
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["nginx-tf"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}

# --- VM ---
resource "google_compute_instance" "vm" {
  name         = "vm-tp1-tf"
  machine_type = "e2-small"
  zone         = var.zone
  tags         = ["nginx-tf"]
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

  network_interface {
    network = "default"
    access_config {} # IP externe ephemere
  }

  # Compte de service Compute Engine par defaut (sans ce bloc : aucune identite)
  service_account {
    scopes = ["cloud-platform"]
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    apt-get update
    apt-get install -y nginx
    echo "Bonjour depuis $(hostname)" > /var/www/html/index.html
  EOT
}

# --- Sorties ---
output "vm_ip_externe" {
  value = google_compute_instance.vm.network_interface[0].access_config[0].nat_ip
}

output "vm_url" {
  value = "http://${google_compute_instance.vm.network_interface[0].access_config[0].nat_ip}"
}

output "vm_ssh" {
  value = "gcloud compute ssh ${google_compute_instance.vm.name} --zone=${var.zone} --project=${var.project_id}"
}
