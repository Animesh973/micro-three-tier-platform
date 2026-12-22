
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

  # Username lookup
  global_secondary_index {
    name            = "username-index"
    projection_type = "ALL"

    key_schema {
      attribute_name = "usernameLower"
      key_type       = "HASH"
    }
  }

  # Email lookup
  global_secondary_index {
    name            = "email-index"
    projection_type = "ALL"

    key_schema {
      attribute_name = "emailLower"
      key_type       = "HASH"
    }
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

  # User contract lookup, ordered by upload date
  global_secondary_index {
    name            = "owner-upload-date-index"
    projection_type = "ALL"

    key_schema {
      attribute_name = "ownerUsername"
      key_type       = "HASH"
    }

    key_schema {
      attribute_name = "uploadDate"
      key_type       = "RANGE"
    }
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


# --------------------------------------------------
# RATE LIMITS TABLE
# --------------------------------------------------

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
