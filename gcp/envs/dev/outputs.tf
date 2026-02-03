output "ingress_ip" {
  value = google_compute_global_address.ingress_ip.address
}

output "postgres_endpoint" {
  value = module.db_pg.db_endpoint
}

output "redis_endpoint" {
  value = "${module.redis.host}:${module.redis.port}"
}

output "gcs_bucket" {
  value = module.gcs.bucket_name
}

output "gke_cluster_name" {
  value = module.gke.cluster_name
}
