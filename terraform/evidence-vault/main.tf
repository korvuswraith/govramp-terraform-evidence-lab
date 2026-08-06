terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project             = var.project_name
      Environment         = var.environment
      ManagedBy           = "Terraform"
      ComplianceFramework = "HITRUST-aligned"
      DataClassification  = "Restricted"
      SystemOwner         = "SecurityEngineering"
      EvidenceOwner       = "GRC"
      ContainsPHI         = "false"
    }
  }
}

# ------------------------------------------------------------
# Dedicated KMS key for compliance evidence
# ------------------------------------------------------------

resource "aws_kms_key" "evidence" {
  description             = "KMS key for the HITRUST-aligned evidence vault"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = {
    Name          = "${var.project_name}-evidence-key"
    ControlDomain = "CryptographicControls"
  }
}

resource "aws_kms_alias" "evidence" {
  name          = "alias/${var.project_name}-evidence"
  target_key_id = aws_kms_key.evidence.key_id
}

# ------------------------------------------------------------
# S3 evidence vault
#
# Object Lock must be enabled when the bucket is created.
# ------------------------------------------------------------

resource "aws_s3_bucket" "vault" {
  bucket              = var.evidence_bucket_name
  object_lock_enabled = true
  force_destroy       = false

  tags = {
    Name    = var.evidence_bucket_name
    Purpose = "ImmutableComplianceEvidence"
  }
}

# ------------------------------------------------------------
# Block all forms of public access
# ------------------------------------------------------------

resource "aws_s3_bucket_public_access_block" "vault" {
  bucket = aws_s3_bucket.vault.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ------------------------------------------------------------
# Enable versioning
#
# Object Lock depends on S3 versioning.
# ------------------------------------------------------------

resource "aws_s3_bucket_versioning" "vault" {
  bucket = aws_s3_bucket.vault.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ------------------------------------------------------------
# Encrypt all evidence using the dedicated KMS key
# ------------------------------------------------------------

resource "aws_s3_bucket_server_side_encryption_configuration" "vault" {
  bucket = aws_s3_bucket.vault.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.evidence.arn
    }

    bucket_key_enabled       = true
    blocked_encryption_types = ["SSE-C"]
  }
}

# ------------------------------------------------------------
# Apply Object Lock retention
#
# GOVERNANCE mode is safer for a lab because an authorized
# administrator can bypass retention during teardown.
#
# Do not use COMPLIANCE mode for this short practice lab.
# ------------------------------------------------------------

resource "aws_s3_bucket_object_lock_configuration" "vault" {
  bucket = aws_s3_bucket.vault.id

  depends_on = [
    aws_s3_bucket_versioning.vault
  ]

  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = var.object_lock_retention_days
    }
  }
}

# ------------------------------------------------------------
# Deny access over unencrypted HTTP connections
# ------------------------------------------------------------

data "aws_iam_policy_document" "vault" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = [
      "s3:*"
    ]

    resources = [
      aws_s3_bucket.vault.arn,
      "${aws_s3_bucket.vault.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "vault" {
  bucket = aws_s3_bucket.vault.id
  policy = data.aws_iam_policy_document.vault.json

  depends_on = [
    aws_s3_bucket_public_access_block.vault
  ]
}

# ------------------------------------------------------------
# Archive older evidence to lower-cost storage
# ------------------------------------------------------------

resource "aws_s3_bucket_lifecycle_configuration" "vault" {
  bucket = aws_s3_bucket.vault.id

  depends_on = [
    aws_s3_bucket_versioning.vault
  ]

  rule {
    id     = "archive-evidence"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }

    noncurrent_version_transition {
      noncurrent_days = 90
      storage_class   = "GLACIER"
    }
  }
}