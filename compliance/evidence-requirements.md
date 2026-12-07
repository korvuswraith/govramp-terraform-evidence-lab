# Evidence Requirements

## Purpose

Defines the artifacts that must be captured after every deployment of
`terraform/evidence-vault` to demonstrate that the control objectives in
[govramp-nist-control-map.yaml](govramp-nist-control-map.yaml) are met at
runtime, not just declared in source.

## Required artifacts

| Artifact | Source | Demonstrates |
|---|---|---|
| `state.json` | `terraform show -json` | Deployed resource configuration |
| `bucket-encryption.json` | `aws s3api get-bucket-encryption` | SSE-KMS is enabled on the vault |
| `kms-key.json` | `aws kms describe-key` | KMS key configuration |
| `kms-rotation.json` | `aws kms get-key-rotation-status` | Automatic key rotation is on |
| `object-lock.json` | `aws s3api get-object-lock-configuration` | Object Lock (GOVERNANCE mode) is active |
| `lifecycle.json` | `aws s3api get-bucket-lifecycle-configuration` | Archival/retention rules are in place |
| `versioning.json` | `aws s3api get-bucket-versioning` | Versioning is enabled |
| `public-access-block.json` | `aws s3api get-public-access-block` | All four public-access blocks are on |
| `terraform-version.txt` | `terraform version` | Reproducibility of the deployment toolchain |
| `commit.txt` | `git rev-parse HEAD` | Links the evidence to the exact source revision |
| `manifest.sha256` | `sha256sum` over every artifact above | Tamper-evidence for the evidence set itself |

## Handling

Each artifact is hashed into `manifest.sha256` and uploaded into the
Object-Lock-protected vault created by `terraform/evidence-vault`, so the
evidence set becomes immutable for the configured retention period.

Because these artifacts contain a real AWS account ID, KMS key ARNs, and
the deployed S3 bucket name, generated evidence is **not committed to
this repository**. `evidence/` is git-ignored; regenerate it locally
against your own AWS account when you need a fresh set.

## Known gap

Audit Logging and Monitoring evidence (S3 access logs / CloudTrail data
events) for AU-2 / AU-3 / AU-6 is not yet collected because the
underlying Terraform resource does not exist yet — see the
`not_implemented` entry in
[govramp-nist-control-map.yaml](govramp-nist-control-map.yaml) and Future
Improvements in the root README.
