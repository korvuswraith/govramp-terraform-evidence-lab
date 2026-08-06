output "evidence_bucket_name" {
  description = "Name of the S3 evidence vault"
  value       = aws_s3_bucket.vault.id
}

output "evidence_bucket_arn" {
  description = "ARN of the S3 evidence vault"
  value       = aws_s3_bucket.vault.arn
}

output "evidence_kms_key_id" {
  description = "ID of the KMS key used to encrypt evidence"
  value       = aws_kms_key.evidence.key_id
}

output "evidence_kms_key_arn" {
  description = "ARN of the KMS key used to encrypt evidence"
  value       = aws_kms_key.evidence.arn
}

output "evidence_kms_alias" {
  description = "Alias assigned to the evidence KMS key"
  value       = aws_kms_alias.evidence.name
}

output "evidence_s3_uri" {
  description = "S3 URI of the evidence vault"
  value       = "s3://${aws_s3_bucket.vault.id}"
}