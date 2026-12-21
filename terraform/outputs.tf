output "datalake_bucket" {
  description = "Nom du bucket du data lake"
  value       = aws_s3_bucket.datalake.bucket
}

output "datalake_layers" {
  description = "Préfixes des couches medallion"
  value       = [for k in aws_s3_object.layer_prefix : "s3://${aws_s3_bucket.datalake.bucket}/${k.key}"]
}

output "airflow_role_arn" {
  description = "ARN du rôle IAM utilisé par Airflow"
  value       = aws_iam_role.airflow.arn
}
