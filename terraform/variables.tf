variable "project_name" {
  description = "Nom court du projet, utilisé pour nommer les ressources"
  type        = string
  default     = "risque-defaillance"
}

variable "environment" {
  description = "Environnement cible (dev, demo)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "Région AWS (Paris par défaut)"
  type        = string
  default     = "eu-west-3"
}

variable "use_localstack" {
  description = "true pour déployer sur LocalStack au lieu d'AWS"
  type        = bool
  default     = false
}

variable "localstack_endpoint" {
  description = "URL de LocalStack vue depuis la machine qui lance Terraform"
  type        = string
  default     = "http://localhost:4566"
}

variable "layers" {
  description = "Couches du data lake (architecture medallion)"
  type        = list(string)
  default     = ["bronze", "silver", "gold"]
}

variable "noncurrent_version_retention_days" {
  description = "Durée de conservation des anciennes versions d'objets"
  type        = number
  default     = 30
}
