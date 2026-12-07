# TP08 - Test de charge et auto-reparation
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

# --- IP externe statique ---
resource "google_compute_address" "ip_vm" {
  name   = "ip-vm-tf"
  region = var.region
}

# --- VM ---
resource "google_compute_instance" "vm" {
  name         = "vm-tp1-tf"
  machine_type = "e2-medium"
  zone         = var.zone
  tags         = ["nginx-tf"]
  labels = {
    env   = "formation"
    outil = "terraform"
  }

  allow_stopping_for_update = true
  # VM arretee : disque dans un etat coherent pour creer l'image
  desired_status = "TERMINATED"
  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = "default"
    access_config {
      nat_ip = google_compute_address.ip_vm.address # IP externe statique
    }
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

# --- Image personnalisee a partir du disque de demarrage de la VM ---
resource "google_compute_image" "img" {
  name              = "img-nginx-tf"
  family            = "nginx-formation-tf"
  source_disk       = google_compute_instance.vm.boot_disk[0].source
  storage_locations = [var.region]
  labels = {
    env = "formation"
  }
}

# --- Modele d'instance (immuable : toute modification cree un nouveau modele) ---
resource "google_compute_instance_template" "tpl" {
  name_prefix  = "tpl-nginx-tf-"
  machine_type = "e2-small"
  tags         = ["nginx-tf"]
  labels = {
    env = "formation"
    app = "nginx"
  }

  disk {
    source_image = google_compute_image.img.self_link
    boot         = true
    auto_delete  = true
    disk_size_gb = 10
    disk_type    = "pd-balanced"
  }

  network_interface {
    network = "default"
    access_config {} # IP externe ephemere
  }

  service_account {
    scopes = ["cloud-platform"]
  }

  lifecycle {
    create_before_destroy = true
  }
}

# --- Verification d'etat HTTP ---
resource "google_compute_health_check" "hc" {
  name                = "hc-http-tf"
  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = 80
    request_path = "/"
  }
}

# --- Pare-feu : sondes de verification d'etat Google ---
resource "google_compute_firewall" "allow_health_check" {
  name          = "allow-health-check-tf"
  network       = "default"
  direction     = "INGRESS"
  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]
  target_tags   = ["nginx-tf"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# --- Groupe d'instances gere regional ---
resource "google_compute_region_instance_group_manager" "mig" {
  name                             = "mig-nginx-tf"
  region                           = var.region
  base_instance_name               = "mig-nginx-tf"
  distribution_policy_zones        = ["${var.region}-b", "${var.region}-c", "${var.region}-d"]
  distribution_policy_target_shape = "BALANCED"

  version {
    instance_template = google_compute_instance_template.tpl.id
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.hc.id
    initial_delay_sec = 120
  }

  update_policy {
    type                  = "PROACTIVE"
    minimal_action        = "REPLACE"
    max_surge_fixed       = 3
    max_unavailable_fixed = 0
  }
}

# --- Autoscaler ---
resource "google_compute_region_autoscaler" "autoscaler" {
  name   = "as-nginx-tf"
  region = var.region
  target = google_compute_region_instance_group_manager.mig.id

  autoscaling_policy {
    min_replicas    = 1
    max_replicas    = 3
    cooldown_period = 60 # periode d'initialisation
    mode            = "ON"

    cpu_utilization {
      target = 0.6
    }

    # Reduction progressive : au plus 1 VM supprimee par fenetre de 5 minutes
    scale_in_control {
      max_scaled_in_replicas {
        fixed = 1
      }
      time_window_sec = 300
    }

  }
}

output "commande_instances" {
  value = "gcloud compute instance-groups managed list-instances ${google_compute_region_instance_group_manager.mig.name} --region=${var.region} --project=${var.project_id}"
}
