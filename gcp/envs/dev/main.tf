locals {
  mono_host          = "git.${var.base_domain}"
  ui_host            = "app.${var.base_domain}"
  orion_host         = "orion.${var.base_domain}"
  campsite_host      = "api.${var.base_domain}"
  campsite_auth_host = "auth.${var.base_domain}"
  sync_host          = "sync.${var.base_domain}"
}

provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_client_config" "current" {}

module "vpc" {
  source              = "../../modules/vpc"
  name                = "mega-vpc"
  region              = var.region
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidrs = ["10.0.1.0/24"]
  private_subnet_cidrs = [
    "10.0.10.0/24",
  ]
}

module "gcs" {
  source   = "../../modules/gcs"
  name     = var.gcs_bucket
  location = var.region
}

module "filestore" {
  source            = "../../modules/filestore"
  name              = "${var.app_suffix}-mega-filestore"
  location          = var.zone
  network           = module.vpc.vpc_self_link
  capacity_gb       = var.filestore_capacity_gb
  file_share_name   = "mega"
  reserved_ip_range = "10.0.20.0/29"
}

module "db_pg" {
  source                            = "../../modules/cloud_sql"
  name                              = "${var.app_suffix}-mega-postgres"
  database_version                  = "POSTGRES_17"
  region                            = var.region
  tier                              = "db-f1-micro"
  private_network                   = module.vpc.vpc_self_link
  enable_private_service_connection = true
  db_name                           = var.db_schema
  db_username                       = var.db_username
  db_password                       = var.db_password
  enable_public_ip                  = false
}

module "db_mysql" {
  count                             = var.enable_mysql ? 1 : 0
  source                            = "../../modules/cloud_sql"
  name                              = "${var.app_suffix}-mega-mysql"
  database_version                  = "MYSQL_8_0"
  region                            = var.region
  tier                              = "db-f1-micro"
  private_network                   = module.vpc.vpc_self_link
  enable_private_service_connection = false
  db_name                           = "demo_db"
  db_username                       = var.db_username
  db_password                       = var.db_password
  enable_public_ip                  = false
}

module "redis" {
  source         = "../../modules/redis"
  name           = "${var.app_suffix}-mega-redis"
  region         = var.region
  network        = module.vpc.vpc_self_link
  memory_size_gb = 1
}

module "gke" {
  source     = "../../modules/gke"
  name       = "${var.app_suffix}-mega-gke"
  region     = var.region
  network    = module.vpc.vpc_self_link
  subnetwork = module.vpc.private_subnet_self_links[0]
  node_count = 2
  node_tags  = ["mega-gke"]
}

data "google_container_cluster" "gke" {
  name     = module.gke.cluster_name
  location = var.region
}

provider "kubernetes" {
  host                   = "https://${data.google_container_cluster.gke.endpoint}"
  token                  = data.google_client_config.current.access_token
  cluster_ca_certificate = base64decode(data.google_container_cluster.gke.master_auth[0].cluster_ca_certificate)
}

module "mono_engine" {
  source         = "../../modules/gke_service"
  name           = "mono-engine"
  image          = "public.ecr.aws/m8q5m4u3/mega:mono-0.1.0-pre-release"
  container_port = 8000
  replicas       = 1

  env = [
    {
      name  = "MEGA_ALLOWED_CORS_ORIGINS"
      value = "http://local.${var.base_domain}, https://${local.ui_host}, http://app.gitmono.test"
    },
    {
      name  = "MEGA_AUTHENTICATION__ENABLE_HTTP_PUSH"
      value = "true"
    },
    {
      name  = "MEGA_BUILD__ENABLE_BUILD"
      value = "true"
    },
    {
      name  = "MEGA_DATABASE__DB_URL"
      value = "postgres://${var.db_username}:${var.db_password}@${module.db_pg.db_endpoint}/${var.db_schema}"
    },
    {
      name  = "MEGA_LFS__STORAGE_TYPE"
      value = "gcs"
    },
    {
      name  = "MEGA_MONOREPO__STORAGE_TYPE"
      value = "gcs"
    },
    {
      name  = "MEGA_OBJECT_STORAGE__GCS__BUCKET"
      value = var.gcs_bucket
    },
    {
      name  = "MEGA_REDIS__URL"
      value = "redis://${module.redis.host}:${module.redis.port}"
    },
  ]

  volumes = [
    {
      name       = "mega-filestore"
      nfs_server = module.filestore.ip_address
      nfs_path   = "/${module.filestore.file_share_name}"
    }
  ]

  volume_mounts = [
    {
      name       = "mega-filestore"
      mount_path = "/opt/mega/vault"
      read_only  = false
    },
    {
      name       = "mega-filestore"
      mount_path = "/opt/mega/etc"
      read_only  = false
    },
  ]
}

module "mega_ui" {
  source         = "../../modules/gke_service"
  name           = "mega-ui"
  image          = "public.ecr.aws/m8q5m4u3/mega:mega-ui-${var.ui_env}-0.1.0-pre-release"
  container_port = 3000
  replicas       = 1
  env            = []
}

module "mega_web_sync" {
  source         = "../../modules/gke_service"
  name           = "mega-web-sync"
  image          = "public.ecr.aws/m8q5m4u3/mega:mega-web-sync-server-0.1.0-pre-release"
  container_port = 9000
  replicas       = 1

  env = [
    {
      name  = "APP_ENV"
      value = "development"
    },
    {
      name  = "NEXT_PUBLIC_SYNC_URL"
      value = "wss://${local.sync_host}"
    },
  ]
}

module "orion_server" {
  source         = "../../modules/gke_service"
  name           = "orion-server"
  image          = "public.ecr.aws/m8q5m4u3/mega:orion-server-0.1.0-pre-release"
  container_port = 8004
  replicas       = 1

  env = [
    {
      name  = "ALLOWED_CORS_ORIGINS"
      value = "http://local.${var.base_domain}, https://${local.ui_host}, http://app.gitmono.test"
    },
    {
      name  = "AWS_ACCESS_KEY_ID"
      value = var.s3_key
    },
    {
      name  = "AWS_DEFAULT_REGION"
      value = var.region
    },
    {
      name  = "AWS_SECRET_ACCESS_KEY"
      value = var.s3_secret_key
    },
    {
      name  = "BUCKET_NAME"
      value = var.gcs_bucket
    },
    {
      name  = "S3_ENDPOINT_URL"
      value = var.s3_endpoint_url
    },
    {
      name  = "BUILD_LOG_DIR"
      value = "/tmp/megadir/buck2ctl"
    },
    {
      name  = "DATABASE_URL"
      value = "postgres://${var.db_username}:${var.db_password}@${module.db_pg.db_endpoint}/${var.db_schema}"
    },
    {
      name  = "LOGGER_STORAGE_TYPE"
      value = "s3"
    },
    {
      name  = "MONOBASE_URL"
      value = "https://${local.mono_host}"
    },
    {
      name  = "PORT"
      value = "8004"
    },
  ]
}

module "campsite_api" {
  source         = "../../modules/gke_service"
  name           = "campsite-api"
  image          = "public.ecr.aws/m8q5m4u3/mega:campsite-0.1.0-pre-release"
  container_port = 8080
  replicas       = 1

  env = [
    {
      name  = "DEV_APP_URL"
      value = "http://${local.ui_host}"
    },
    {
      name  = "PORT"
      value = "8080"
    },
    {
      name  = "RAILS_ENV"
      value = var.rails_env
    },
    {
      name  = "RAILS_MASTER_KEY"
      value = var.rails_master_key
    },
    {
      name  = "SERVER_COMMAND"
      value = "bundle exec puma"
    }
  ]
}

resource "google_compute_global_address" "ingress_ip" {
  name = "${var.app_suffix}-mega-ingress"
}

module "mega_ingress" {
  source         = "../../modules/ingress"
  name           = "mega-ingress"
  static_ip_name = google_compute_global_address.ingress_ip.name
  managed_certificate_domains = [
    local.mono_host,
    local.ui_host,
    local.orion_host,
    local.campsite_host,
    local.campsite_auth_host,
    local.sync_host,
  ]
  rules = [
    {
      host         = local.mono_host
      service_name = module.mono_engine.service_name
      service_port = module.mono_engine.service_port
    },
    {
      host         = local.ui_host
      service_name = module.mega_ui.service_name
      service_port = module.mega_ui.service_port
    },
    {
      host         = local.sync_host
      service_name = module.mega_web_sync.service_name
      service_port = module.mega_web_sync.service_port
    },
    {
      host         = local.orion_host
      service_name = module.orion_server.service_name
      service_port = module.orion_server.service_port
    },
    {
      host         = local.campsite_host
      service_name = module.campsite_api.service_name
      service_port = module.campsite_api.service_port
    },
    {
      host         = local.campsite_auth_host
      service_name = module.campsite_api.service_name
      service_port = module.campsite_api.service_port
    },
  ]
}
