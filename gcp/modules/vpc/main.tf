locals {
  public_subnet_map  = { for idx, cidr in var.public_subnet_cidrs : idx => cidr }
  private_subnet_map = { for idx, cidr in var.private_subnet_cidrs : idx => cidr }
}

resource "google_compute_network" "main" {
  name                    = var.name
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "public" {
  for_each = local.public_subnet_map

  name          = "${var.name}-public-${each.key}"
  ip_cidr_range = each.value
  region        = var.region
  network       = google_compute_network.main.self_link
}

resource "google_compute_subnetwork" "private" {
  for_each = local.private_subnet_map

  name                     = "${var.name}-private-${each.key}"
  ip_cidr_range            = each.value
  region                   = var.region
  network                  = google_compute_network.main.self_link
  private_ip_google_access = var.enable_private_google_access
}

resource "google_compute_router" "nat" {
  count = var.create_nat && length(var.private_subnet_cidrs) > 0 ? 1 : 0

  name    = "${var.name}-router"
  region  = var.region
  network = google_compute_network.main.self_link
}

resource "google_compute_router_nat" "nat" {
  count = var.create_nat && length(var.private_subnet_cidrs) > 0 ? 1 : 0

  name                               = "${var.name}-nat"
  router                             = google_compute_router.nat[0].name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  dynamic "subnetwork" {
    for_each = google_compute_subnetwork.private
    content {
      name                    = subnetwork.value.self_link
      source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
    }
  }
}

resource "google_compute_firewall" "allow_internal" {
  name    = "${var.name}-allow-internal"
  network = google_compute_network.main.self_link

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = [var.vpc_cidr]
}

resource "google_compute_firewall" "allow_ssh" {
  count   = var.allow_ssh ? 1 : 0
  name    = "${var.name}-allow-ssh"
  network = google_compute_network.main.self_link

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
}

resource "google_compute_firewall" "allow_health_checks" {
  name    = "${var.name}-allow-health-checks"
  network = google_compute_network.main.self_link

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "3000", "8000", "8004", "8080", "9000"]
  }

  source_ranges = var.health_check_source_ranges
  target_tags   = var.gke_node_tags
}
