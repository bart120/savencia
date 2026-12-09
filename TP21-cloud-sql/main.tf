# TP21 - Cloud SQL pour PostgreSQL
# Dossier de travail : ~/tf-sql
# Usage : terraform apply -var="project_id=inow-gcpform-sXX" -var="db_password=..."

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

variable "db_password" {
  description = "Mot de passe de l'utilisateur app"
  type        = string
  sensitive   = true
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# --- Instance PostgreSQL : la plus petite configuration possible ---
resource "google_sql_database_instance" "pg" {
  name             = "pg-formation-tf"
  region           = var.region
  database_version = "POSTGRES_16"

  settings {
    edition           = "ENTERPRISE"
    tier              = "db-f1-micro"
    availability_type = "ZONAL" # "REGIONAL" pour la haute disponibilite
    disk_type         = "PD_SSD"
    disk_size         = 10
    disk_autoresize   = true

    backup_configuration {
      enabled                        = true
      start_time                     = "02:00"
      point_in_time_recovery_enabled = true
    }

    ip_configuration {
      ipv4_enabled = true
    }

    maintenance_window {
      day  = 7 # dimanche
      hour = 3
    }

    deletion_protection_enabled = false
  }

  # Formation : autoriser terraform destroy
  deletion_protection = false
}

# --- Base de donnees ---
resource "google_sql_database" "boutique" {
  name     = "boutique"
  instance = google_sql_database_instance.pg.name
}

# --- Utilisateur applicatif ---
resource "google_sql_user" "app" {
  name     = "app"
  instance = google_sql_database_instance.pg.name
  password = var.db_password
}

output "connection_name" {
  value = google_sql_database_instance.pg.connection_name
}

output "public_ip" {
  value = google_sql_database_instance.pg.public_ip_address
}
