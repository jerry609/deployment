output "vpc_id" {
  value = google_compute_network.main.id
}

output "vpc_self_link" {
  value = google_compute_network.main.self_link
}

output "public_subnet_ids" {
  value = [for s in google_compute_subnetwork.public : s.id]
}

output "public_subnet_self_links" {
  value = [for s in google_compute_subnetwork.public : s.self_link]
}

output "private_subnet_ids" {
  value = [for s in google_compute_subnetwork.private : s.id]
}

output "private_subnet_self_links" {
  value = [for s in google_compute_subnetwork.private : s.self_link]
}
