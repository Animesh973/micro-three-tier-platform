
# --------------------------------------------------
# USERS TABLE
# --------------------------------------------------

resource "aws_dynamodb_table" "users" {
  name         = var.users_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "usernameLower"
    type = "S"
  }

  attribute {
    name = "emailLower"
    type = "S"
  }

  # Username lookup, case-insensitive when the
  # application stores usernameLower in lowercase.
  global_secondary_index {
    name            = "username-index"
    hash_key        = "usernameLower"
    projection_type = "ALL"
  }

  # Email lookup, case-insensitive when the
  # application stores emailLower in lowercase.
  global_secondary_index {
    name            = "email-index"
    hash_key        = "emailLower"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = var.point_in_time_recovery_enabled
  }

  server_side_encryption {
    enabled = true
  }

  deletion_protection_enabled = var.deletion_protection_enabled

  tags = {
    Name        = "${var.project_name}-users"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# CONTRACTS TABLE
# --------------------------------------------------

resource "aws_dynamodb_table" "contracts" {
  name         = var.contracts_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "ownerUsername"
    type = "S"
  }

  attribute {
    name = "uploadDate"
    type = "S"
  }

  # Supports listing contracts belonging to a user,
  # ordered by uploadDate.
  global_secondary_index {
    name            = "owner-upload-date-index"
    hash_key        = "ownerUsername"
    range_key       = "uploadDate"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = var.point_in_time_recovery_enabled
  }

  server_side_encryption {
    enabled = true
  }

  deletion_protection_enabled = var.deletion_protection_enabled

  tags = {
    Name        = "${var.project_name}-contracts"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

resource "aws_dynamodb_table" "rate_limits" {
  name         = "${var.project_name}-rate-limits"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "username"

  attribute {
    name = "username"
    type = "S"
  }

  point_in_time_recovery {
    enabled = var.point_in_time_recovery_enabled
  }

  tags = {
    Name        = "${var.project_name}-rate-limits"
    Environment = var.environment
    Project     = var.project_name
  }
}
