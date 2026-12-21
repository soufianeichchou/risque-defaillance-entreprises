locals {
  bucket_name = "${var.project_name}-datalake-${var.environment}"
}

resource "aws_s3_bucket" "datalake" {
  bucket        = local.bucket_name
  force_destroy = true # projet de démonstration : permet un terraform destroy complet
}

# Versioning : on peut revenir sur un fichier écrasé par erreur
resource "aws_s3_bucket_versioning" "datalake" {
  bucket = aws_s3_bucket.datalake.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Aucun accès public, quelle que soit la policy ou l'ACL
resource "aws_s3_bucket_public_access_block" "datalake" {
  bucket = aws_s3_bucket.datalake.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Chiffrement côté serveur par défaut
resource "aws_s3_bucket_server_side_encryption_configuration" "datalake" {
  bucket = aws_s3_bucket.datalake.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Les anciennes versions sont purgées pour maîtriser les coûts
resource "aws_s3_bucket_lifecycle_configuration" "datalake" {
  bucket = aws_s3_bucket.datalake.id

  rule {
    id     = "purge-anciennes-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_retention_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.datalake]
}

# Préfixes bronze/, silver/, gold/ matérialisés pour rendre la structure visible
resource "aws_s3_object" "layer_prefix" {
  for_each = toset(var.layers)

  bucket  = aws_s3_bucket.datalake.id
  key     = "${each.value}/"
  content = ""
}
