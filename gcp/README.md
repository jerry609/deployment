## GCP Terraform Deployment

This directory provides a GCP Terraform layout that mirrors the AWS layout under `deployment/`.
It provisions the core platform services and a GKE-based runtime for Mega.

### Prerequisites

- Google Cloud project with billing enabled.
- APIs enabled:
  - Compute Engine
  - Kubernetes Engine
  - Cloud SQL Admin
  - Cloud Memorystore
  - Filestore
  - Service Networking
  - IAM
- `gcloud` authenticated:
  ```bash
  gcloud auth application-default login
  gcloud config set project <PROJECT_ID>
  ```

### Configure variables

Create `deployment/gcp/envs/dev/terraform.tfvars`:

```hcl
project_id      = "your-gcp-project"
region          = "us-central1"
zone            = "us-central1-b"
base_domain     = "example.com"
app_suffix      = "mega-dev"
ui_env          = "dev"
rails_env       = "development"
rails_master_key = "your-rails-master-key"
db_username     = "gitmega"
db_password     = "password"
db_schema       = "mono"
gcs_bucket      = "mega-dev-objects"
```

### Apply

```bash
cd deployment/gcp/envs/dev
terraform init
terraform apply
```

### Notes

- The GKE Ingress uses a global static IP and ManagedCertificate. You must point DNS
  records (A/AAAA) for `${base_domain}` subdomains to the `ingress_ip` output.
- Filestore is provisioned for shared storage. Mounting it inside pods requires a CSI driver
  or a custom deployment step. This scaffold mounts Filestore via NFS in the mono-engine
  deployment (see `gcp/envs/dev/main.tf`).
- Orion server logging is configured as S3-compatible by default. For GCS, use HMAC keys
  (`s3_key`/`s3_secret_key`) or switch to local logging if preferred.
