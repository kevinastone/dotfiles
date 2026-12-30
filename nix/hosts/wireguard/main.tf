# Provisions the WireGuard GCE host (Always Free e2-micro in us-west1) with a static IPv4.
# See README.md for full bootstrap and DNS cutover instructions.

terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

variable "project" {
  type    = string
  default = "kevinastone"
}

variable "region" {
  type    = string
  default = "us-west1"
}

variable "zone" {
  type    = string
  default = "us-west1-b"
}

variable "machine_type" {
  type        = string
  default     = "e2-micro"
  description = "Use e2-small during initial nix-provision kexec, then return to Always Free e2-micro"
}

variable "ssh_user" {
  type        = string
  default     = "nixos"
  description = "Temporary SSH username provisioned in GCE instance metadata for initial Debian -> NixOS bootstrap"
}

provider "google" {
  project = var.project
  region  = var.region
  zone    = var.zone
}

# Authenticates via CLOUDFLARE_API_TOKEN environment variable (Zone:Read + DNS:Edit)
provider "cloudflare" {}

data "cloudflare_zones" "domain" {
  name = "kevinastone.com"
}

resource "google_compute_address" "wireguard" {
  name         = "wireguard-standard"
  region       = var.region
  network_tier = "STANDARD"

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_compute_firewall" "wireguard" {
  name    = "wireguard"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  allow {
    protocol = "udp"
    ports    = ["51820"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["wireguard"]
}

resource "google_compute_instance" "wireguard" {
  name                      = "wireguard"
  machine_type              = var.machine_type
  zone                      = var.zone
  allow_stopping_for_update = true
  tags                      = ["wireguard"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-13"
      size  = 20
      type  = "pd-standard"
    }
  }

  # NixOS UEFI kernels are unsigned; disable Secure Boot on Shielded VM
  shielded_instance_config {
    enable_secure_boot = false
  }

  network_interface {
    network = "default"
    access_config {
      nat_ip       = google_compute_address.wireguard.address
      network_tier = "STANDARD"
    }
  }

  metadata = {
    ssh-keys = join("\n", [
      for f in sort(fileset("${path.module}/../../keys", "*.pub")) :
      "${var.ssh_user}:${trimspace(file("${path.module}/../../keys/${f}"))}"
    ])
  }

  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image]
  }
}

resource "cloudflare_dns_record" "wireguard" {
  zone_id = data.cloudflare_zones.domain.result[0].id
  name    = "wireguard.kevinastone.com"
  type    = "A"
  content = google_compute_address.wireguard.address
  ttl     = 300
  proxied = false
}

output "public_ip" {
  value = google_compute_address.wireguard.address
}
