variable "aws_region" {
  description = "AWS Region where the evidence vault will be deployed"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short name used for resource names and tags"
  type        = string
  default     = "govramp-evidence-lab"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "lab"

  validation {
    condition = contains(
      ["lab", "development", "test", "staging", "production"],
      var.environment
    )

    error_message = "Environment must be lab, development, test, staging, or production."
  }
}

variable "evidence_bucket_name" {
  description = "Globally unique name for the S3 evidence vault"
  type        = string

  validation {
    condition = (
      length(var.evidence_bucket_name) >= 3 &&
      length(var.evidence_bucket_name) <= 63 &&
      can(regex(
        "^[a-z0-9][a-z0-9.-]*[a-z0-9]$",
        var.evidence_bucket_name
      ))
    )

    error_message = "The bucket name must be 3 to 63 characters and use lowercase letters, numbers, periods, or hyphens."
  }
}

variable "object_lock_retention_days" {
  description = "Number of days evidence remains under governance retention"
  type        = number
  default     = 1

  validation {
    condition = (
      var.object_lock_retention_days >= 1 &&
      floor(var.object_lock_retention_days) == var.object_lock_retention_days
    )

    error_message = "Retention must be a whole number of at least one day."
  }
}