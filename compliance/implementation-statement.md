# GovRAMP-Aligned Implementation Statement

## Control Area

Access Control (AC-3)

## Control Objective

Protected storage and compliance evidence are restricted from public access
and are accessible only through authorized AWS identities.

## Implementation

Public access is disabled using all four Amazon S3 public-access-block
settings. Bucket policies deny requests made over insecure transport.
Permissions are administered through AWS IAM and KMS key policies.

## Evidence

- Terraform source configuration (`terraform/evidence-vault`)
- Terraform state snapshot (`state.json`)
- AWS S3 public-access-block response (`public-access-block.json`)
- AWS bucket policy / encryption response (`bucket-encryption.json`)
- AWS KMS key metadata and rotation status (`kms-key.json`, `kms-rotation.json`)
- SHA-256 evidence manifest (`manifest.sha256`)
- Terraform and provider version record (`terraform-version.txt`)
- Git commit reference for the deployed source (`commit.txt`)

Evidence artifacts are generated locally against a live AWS account and are
not committed to this repository, since they contain real account
identifiers. See `compliance/evidence-requirements.md` for how to
regenerate them.

## Frequency

Configuration is evaluated during each infrastructure deployment.
Runtime configuration evidence is captured after deployment and may
also be captured on a scheduled basis.

## Responsibility

- Control owner: Security Engineering
- Evidence owner: Governance, Risk and Compliance
- System owner: Cloud Engineering

## Limitation

This laboratory demonstrates technical alignment with relevant NIST SP
800-53 Rev. 5 controls in a GovRAMP-style framing. It does not represent
a GovRAMP authorization, FedRAMP authorization, or Authority to Operate
(ATO).
