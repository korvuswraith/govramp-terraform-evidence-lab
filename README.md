# GovRAMP Continuous Evidence Vault

## Overview

A small Terraform lab that provisions an immutable, encrypted AWS S3
vault for storing GovRAMP / NIST 800-53–aligned compliance evidence, plus
the compliance documentation that maps its resources to control
objectives and defines what runtime evidence proves those controls hold.

## Why this project exists

Compliance evidence is usually collected by hand, well after the
infrastructure it describes was deployed, which makes it easy for the
evidence to drift from reality. This lab treats evidence capture as part
of the deployment itself: the same Terraform run that creates the vault
is meant to be followed by a runtime capture step (AWS CLI calls against
the resources it just created), hashed and stored in the vault it just
built, under Object Lock so the evidence can't be quietly edited later.

## Architecture

```
terraform apply  ──►  S3 bucket (Object Lock, versioned, SSE-KMS)
                        │
                        ├── aws_kms_key (rotation enabled)
                        ├── public access fully blocked
                        ├── bucket policy denies plaintext HTTP
                        └── lifecycle: STANDARD_IA @ 30d → GLACIER @ 90d

AWS CLI capture  ──►  state.json, bucket-encryption.json, kms-key.json,
 (post-deploy)         kms-rotation.json, object-lock.json, lifecycle.json,
                        versioning.json, public-access-block.json
                        │
                        ▼
                   manifest.sha256 (hash of every artifact above)
                        │
                        ▼
                   uploaded into the vault it describes
```

## NIST 800-53 / GovRAMP Controls

Control-to-resource mapping lives in
[compliance/govramp-nist-control-map.yaml](compliance/govramp-nist-control-map.yaml).
Five control areas are implemented (Access Control / AC-3, Cryptographic
Controls / SC-28 & SC-13, Configuration Management / CM-6 & CM-2,
Information Integrity / SI-7 & AU-9, Records Protection / AU-9 & AU-11);
Audit Logging and Monitoring (AU-2 / AU-3 / AU-6) is an open gap — see
Future Improvements below. This is a lab demonstrating technical
alignment, not a GovRAMP authorization or ATO.

## Project structure

```
compliance/                  Control map and supporting docs (see compliance/README.md)
terraform/evidence-vault/    The only deployed module — KMS key + Object-Lock S3 vault
```

`terraform/protected-storage/` and `scripts/capture-evidence.sh` /
`scripts/verify-evidence.sh` exist locally as placeholders for a second
module and the evidence automation described above, but are empty and
not part of this repository yet — see Future Improvements.

## Deployment

```bash
cd terraform/evidence-vault
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

See [terraform/evidence-vault/README.md](terraform/evidence-vault/README.md)
for inputs, outputs, and the Object Lock retention-mode tradeoff.

## Evidence collection

After deploying, capture runtime evidence with the AWS CLI calls listed
in [compliance/evidence-requirements.md](compliance/evidence-requirements.md)
(bucket encryption, KMS key + rotation status, Object Lock config,
lifecycle rules, versioning, public-access-block, plus the Terraform
state and version). Hash the set into `manifest.sha256` and upload it
into the vault.

Generated evidence is not committed to this repository — it contains the
real AWS account ID, KMS ARNs, and bucket name of whatever account you
deploy into. `evidence/` is git-ignored for that reason.

## Evidence verification

Re-hash each artifact and diff against `manifest.sha256` to confirm
nothing in the evidence set was altered after capture. Because the vault
enforces Object Lock in GOVERNANCE mode, the uploaded copies additionally
resist modification or deletion for the configured retention window.

## Lessons learned

- Object Lock must be enabled at bucket *creation* — it can't be turned
  on for an existing bucket, and it requires versioning to already be
  configured.
- GOVERNANCE mode (not COMPLIANCE) is the right default for a lab: it
  keeps the retention guarantee meaningful while still letting an
  authorized admin tear the environment down.
- Documentation drifts from code fast. The control map in this repo
  originally referenced Terraform resource names and evidence filenames
  that no longer existed — worth periodically diffing docs against the
  actual `.tf` files rather than trusting them by default.

## Troubleshooting

- **`BucketAlreadyExists` on apply** — the evidence bucket name must be
  globally unique across all of AWS, not just your account. Change
  `evidence_bucket_name` in your `terraform.tfvars`.
- **Object Lock apply fails** — confirm `aws_s3_bucket_versioning.vault`
  applies before `aws_s3_bucket_object_lock_configuration.vault`; the
  module already encodes this via `depends_on`, but a manually edited
  state file can get out of sync.
- **`terraform destroy` fails on the vault** — objects under active
  Object Lock retention can't be deleted until they expire, even by the
  bucket owner in GOVERNANCE mode without an explicit bypass. This is
  expected behavior for a records-protection control, not a bug.

## Future improvements

- Implement `terraform/protected-storage/` (currently an empty stub).
- Implement `scripts/capture-evidence.sh` and `scripts/verify-evidence.sh`
  to automate the manual AWS CLI steps in Evidence Collection /
  Verification above (currently empty stubs).
- Add S3 access logging or CloudTrail data events to close the Audit
  Logging and Monitoring (AU-2 / AU-3 / AU-6) gap in the control map.
