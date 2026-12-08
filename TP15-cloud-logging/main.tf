# TP15 - Cloud Logging
# Fichier cumulatif (TP09 a TP15) - dossier de travail : ~/tf-infra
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

# =====================================================================
# TP11 - Equilibreur de charge d'application externe
# =====================================================================

# --- Pare-feu : sondes de verification d'etat et proxys de l'equilibreur ---
resource "google_compute_firewall" "allow_health_check" {
  name          = "vpc-formation-tf-allow-health-check"
  network       = google_compute_network.vpc.id
  direction     = "INGRESS"
  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]
  target_tags   = ["web-tf"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# --- Modele d'instance : VM sans IP externe dans subnet-web ---
resource "google_compute_instance_template" "web" {
  name_prefix  = "tpl-web-tf-"
  machine_type = "e2-small"
  tags         = ["web-tf"]
  labels = {
    env   = "formation"
    outil = "terraform"
  }

  disk {
    source_image = "debian-cloud/debian-12"
    disk_size_gb = 10
    disk_type    = "pd-balanced"
    boot         = true
    auto_delete  = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.web.id
  }

  service_account {
    scopes = ["cloud-platform"]
  }

  metadata = {
    startup-script = <<-EOT
      #!/bin/bash
      apt-get update
      apt-get install -y nginx
      echo "Servi par $(hostname)" > /var/www/html/index.html
    EOT
  }

  lifecycle {
    create_before_destroy = true
  }
}

# --- Verification d'etat ---
resource "google_compute_health_check" "web" {
  name                = "hc-web-tf"
  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = 80
    request_path = "/"
  }
}

# --- Groupe d'instances gere regional (2 VM) ---
resource "google_compute_region_instance_group_manager" "web" {
  name               = "mig-web-tf"
  region             = var.region
  base_instance_name = "web-tf"
  target_size        = 2

  version {
    instance_template = google_compute_instance_template.web.id
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.web.id
    initial_delay_sec = 120
  }

  depends_on = [google_compute_router_nat.nat]
}

# --- Adresse IP externe statique globale ---
resource "google_compute_global_address" "lb" {
  name = "ip-lb-tf"
}

# --- Service de backend ---
resource "google_compute_backend_service" "web" {
  name                  = "be-web-tf"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  timeout_sec           = 30
  health_checks         = [google_compute_health_check.web.id]

  backend {
    group           = google_compute_region_instance_group_manager.web.instance_group
    balancing_mode  = "UTILIZATION"
    capacity_scaler = 1.0
  }

  log_config {
    enable      = true
    sample_rate = 1.0
  }
}

# --- Mappage d'URL (= nom de l'equilibreur dans la console), proxy, regle de transfert ---
resource "google_compute_url_map" "web" {
  name            = "lb-web-tf"
  default_service = google_compute_backend_service.web.id
}

resource "google_compute_target_http_proxy" "web" {
  name    = "proxy-web-tf"
  url_map = google_compute_url_map.web.id
}

resource "google_compute_global_forwarding_rule" "web" {
  name                  = "fe-web-tf"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_protocol           = "TCP"
  port_range            = "80"
  target                = google_compute_target_http_proxy.web.id
  ip_address            = google_compute_global_address.lb.id
}

output "lb_url" {
  value = "http://${google_compute_global_address.lb.address}"
}

# =====================================================================
# TP12 - Cloud Storage : classes, versions et cycle de vie
# =====================================================================

resource "google_storage_bucket" "donnees" {
  name                        = "${var.project_id}-donnees-tf"
  location                    = upper(var.region)
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true # autorise la suppression d'un bucket non vide
  labels = {
    env   = "formation"
    outil = "terraform"
  }

  versioning {
    enabled = true
  }

  # Standard -> Nearline apres 30 jours
  lifecycle_rule {
    condition {
      age                   = 30
      matches_storage_class = ["STANDARD"]
    }
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }

  # Nearline -> Coldline apres 90 jours
  lifecycle_rule {
    condition {
      age                   = 90
      matches_storage_class = ["NEARLINE"]
    }
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }
  }

  # Suppression apres 365 jours
  lifecycle_rule {
    condition {
      age = 365
    }
    action {
      type = "Delete"
    }
  }

  # On ne garde que 3 versions anciennes de chaque objet
  lifecycle_rule {
    condition {
      num_newer_versions = 3
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }
}

resource "google_storage_bucket_object" "bienvenue" {
  name    = "docs/bienvenue.txt"
  bucket  = google_storage_bucket.donnees.name
  content = "Bonjour depuis Terraform\n"
}

output "bucket_donnees" {
  value = google_storage_bucket.donnees.url
}

# =====================================================================
# TP13 - Disques persistants et instantanes
# =====================================================================

# --- Disque de donnees attache a vm-prive-tf ---
resource "google_compute_disk" "data" {
  name = "disk-data-tf"
  type = "pd-balanced"
  zone = var.zone
  size = 10
  labels = {
    env   = "formation"
    outil = "terraform"
  }
}

resource "google_compute_attached_disk" "data" {
  disk        = google_compute_disk.data.id
  instance    = google_compute_instance.vm_prive.id
  device_name = "data"
}

# --- Planification d'instantanes : tous les jours a 02:00, conserves 7 jours ---
resource "google_compute_resource_policy" "snap_quotidien" {
  name   = "snap-quotidien-tf"
  region = var.region

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "02:00"
      }
    }
    retention_policy {
      max_retention_days    = 7
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }
    snapshot_properties {
      storage_locations = [var.region]
      labels = {
        env = "formation"
      }
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "data" {
  name = google_compute_resource_policy.snap_quotidien.name
  disk = google_compute_disk.data.name
  zone = var.zone
}

# --- Instantane manuel ---
resource "google_compute_snapshot" "data" {
  name              = "snap-data-tf"
  source_disk       = google_compute_disk.data.id
  zone              = var.zone
  storage_locations = [var.region]
}

# --- Nouveau disque restaure a partir de l'instantane ---
resource "google_compute_disk" "restaure" {
  name     = "disk-restaure-tf"
  type     = "pd-balanced"
  zone     = var.zone
  snapshot = google_compute_snapshot.data.id
}

# =====================================================================
# TP14 - Cloud Monitoring : tableau de bord, disponibilite, alertes
# =====================================================================

variable "alert_email" {
  description = "Adresse de notification des alertes (facultatif)"
  type        = string
  default     = ""
}

# --- Canal de notification (cree seulement si une adresse est fournie) ---
resource "google_monitoring_notification_channel" "email" {
  count        = var.alert_email == "" ? 0 : 1
  display_name = "Email formation (tf)"
  type         = "email"
  labels = {
    email_address = var.alert_email
  }
}

# --- Test de disponibilite sur l'equilibreur de charge ---
resource "google_monitoring_uptime_check_config" "lb" {
  display_name = "uptime-lb-tf"
  timeout      = "10s"
  period       = "60s"

  http_check {
    path = "/"
    port = 80
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = google_compute_global_address.lb.address
    }
  }
}

# --- Alerte : le test de disponibilite echoue ---
resource "google_monitoring_alert_policy" "uptime" {
  display_name          = "Site indisponible (tf)"
  combiner              = "OR"
  notification_channels = google_monitoring_notification_channel.email[*].id

  conditions {
    display_name = "Test de disponibilite en echec"
    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND resource.type=\"uptime_url\" AND metric.label.\"check_id\"=\"${google_monitoring_uptime_check_config.lb.uptime_check_id}\""
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "60s"

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.label.host"]
      }

      trigger {
        count = 1
      }
    }
  }

  documentation {
    content   = "Le site publie derriere l'equilibreur de charge ne repond plus."
    mime_type = "text/markdown"
  }
}

# --- Alerte : CPU elevee sur une VM ---
resource "google_monitoring_alert_policy" "cpu" {
  display_name          = "CPU elevee (tf)"
  combiner              = "OR"
  notification_channels = google_monitoring_notification_channel.email[*].id

  conditions {
    display_name = "CPU > 80 % pendant 5 minutes"
    condition_threshold {
      filter          = "resource.type=\"gce_instance\" AND metric.type=\"compute.googleapis.com/instance/cpu/utilization\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0.8
      duration        = "300s"

      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_MEAN"
      }

      trigger {
        count = 1
      }
    }
  }
}

# --- Tableau de bord personnalise ---
resource "google_monitoring_dashboard" "infra" {
  dashboard_json = jsonencode({
    displayName = "Formation - infrastructure (tf)"
    gridLayout = {
      columns = "2"
      widgets = [
        {
          title = "Utilisation CPU des VM"
          xyChart = {
            dataSets = [{
              plotType = "LINE"
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" resource.type=\"gce_instance\""
                  aggregation = {
                    alignmentPeriod  = "60s"
                    perSeriesAligner = "ALIGN_MEAN"
                  }
                }
              }
            }]
          }
        },
        {
          title = "Requetes sur l'equilibreur de charge"
          xyChart = {
            dataSets = [{
              plotType = "LINE"
              timeSeriesQuery = {
                timeSeriesFilter = {
                  filter = "metric.type=\"loadbalancing.googleapis.com/https/request_count\" resource.type=\"https_lb_rule\""
                  aggregation = {
                    alignmentPeriod  = "60s"
                    perSeriesAligner = "ALIGN_RATE"
                  }
                }
              }
            }]
          }
        }
      ]
    }
  })
}

# =====================================================================
# TP15 - Cloud Logging : requetes, journaux d'audit, metrique, export
# =====================================================================

# --- Journaux d'audit "acces aux donnees" pour Cloud Storage ---
resource "google_project_iam_audit_config" "storage" {
  project = var.project_id
  service = "storage.googleapis.com"

  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }
}

# --- Metrique basee sur les journaux : suppressions de VM ---
resource "google_logging_metric" "suppressions_vm" {
  name        = "suppressions-vm-tf"
  description = "Nombre de suppressions de VM (journaux d'audit)"
  filter      = "logName=\"projects/${var.project_id}/logs/cloudaudit.googleapis.com%2Factivity\" AND protoPayload.methodName:\"compute.instances.delete\" AND operation.first=true"

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
  }
}

# --- Bucket d'archivage des journaux ---
resource "google_storage_bucket" "logs" {
  name                        = "${var.project_id}-logs-tf"
  location                    = upper(var.region)
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type          = "SetStorageClass"
      storage_class = "ARCHIVE"
    }
  }
}

# --- Recepteur (sink) : journaux d'audit -> bucket ---
resource "google_logging_project_sink" "audit" {
  name                   = "sink-audit-tf"
  destination            = "storage.googleapis.com/${google_storage_bucket.logs.name}"
  filter                 = "logName:\"cloudaudit.googleapis.com\""
  unique_writer_identity = true
}

# L'identite du recepteur doit pouvoir ecrire dans le bucket
resource "google_storage_bucket_iam_member" "sink_writer" {
  bucket = google_storage_bucket.logs.name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.audit.writer_identity
}
