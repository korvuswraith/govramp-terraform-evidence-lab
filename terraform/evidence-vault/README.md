# evidence-vault

Terraform module that provisions an immutable, encrypted S3 vault for
storing GovRAMP / NIST 800-53–aligned compliance evidence.

For what evidence gets captured *into* this vault after deployment, see
[compliance/evidence-requirements.md](../../compliance/evidence-requirements.md).

## Resources created

| Resource | Purpose |
|---|---|
| `aws_kms_key.evidence` | Dedicated customer-managed key, rotation enabled |
| `aws_kms_alias.evidence` | Human-readable alias for the key |
| `aws_s3_bucket.vault` | Evidence bucket with Object Lock enabled at creation |
| `aws_s3_bucket_public_access_block.vault` | Blocks all four forms of public access |
| `aws_s3_bucket_versioning.vault` | Versioning (required for Object Lock) |
| `aws_s3_bucket_server_side_encryption_configuration.vault` | Enforces SSE-KMS with the dedicated key |
| `aws_s3_bucket_object_lock_configuration.vault` | GOVERNANCE-mode retention, see below |
| `data.aws_iam_policy_document.vault` / `aws_s3_bucket_policy.vault` | Denies any access over plaintext HTTP |
| `aws_s3_bucket_lifecycle_configuration.vault` | Transitions old evidence to STANDARD_IA (30d) then GLACIER (90d) |

## NIST control tags

Resources carry a `NISTControls` tag so control IDs are visible in the AWS
console and Terraform state, not only in docs. Source of truth for status
and evidence mapping remains
[govramp-nist-control-map.yaml](../../compliance/govramp-nist-control-map.yaml).

| Scope | Tag | Value |
|---|---|---|
| Provider `default_tags` (all resources) | `NISTControls` | `AC-3 SC-13 SC-28 CM-2 CM-6 SI-7 AU-9 AU-11` |
| `aws_kms_key.evidence` | `NISTControls` | `SC-13 SC-28` (also `ControlDomain=SC-28`) |
| `aws_s3_bucket.vault` | `NISTControls` | `AC-3 SI-7 AU-9 AU-11` |

IDs are space-separated because AWS tag values disallow commas.

AU-2 / AU-3 / AU-6 are intentionally omitted from tags while logging remains
`not_implemented`.

## Object Lock mode

Retention uses **GOVERNANCE** mode, not COMPLIANCE. That lets an
authorized administrator bypass retention to tear the lab down. Do not
switch this to COMPLIANCE mode outside of a lab environment without
understanding that COMPLIANCE-mode retention cannot be shortened or
removed by anyone, including the account root user, until it expires.

## Inputs

| Variable | Default | Notes |
|---|---|---|
| `aws_region` | `us-east-1` | |
| `project_name` | `govramp-evidence-lab` | Used in resource names and tags |
| `environment` | `lab` | One of `lab`, `development`, `test`, `staging`, `production` |
| `evidence_bucket_name` | *(required)* | Must be globally unique |
| `object_lock_retention_days` | `1` | Whole number of days; 1 day is only appropriate for a lab |

Set real values in a local `terraform.tfvars` (git-ignored — it will
contain your actual bucket name) rather than committing them.

## Outputs

`evidence_bucket_name`, `evidence_bucket_arn`, `evidence_kms_key_id`,
`evidence_kms_key_arn`, `evidence_kms_alias`, `evidence_s3_uri`.

## Deploy

```bash
cd terraform/evidence-vault
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

`terraform.tfstate`, `*.tfvars`, and plan files are git-ignored — they
contain the real AWS account ID, KMS ARNs, and bucket name for whatever
account you deploy into.

## Known gap

This module does not yet configure S3 access logging or CloudTrail data
events, so the Audit Logging and Monitoring controls (AU-2 / AU-3 / AU-6)
in [govramp-nist-control-map.yaml](../../compliance/govramp-nist-control-map.yaml)
are marked `not_implemented`.
