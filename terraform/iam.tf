# Rôle assumé par Airflow pour lire et écrire dans le data lake.
# Principe du moindre privilège : accès limité à ce seul bucket.

data "aws_iam_policy_document" "airflow_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com", "ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "airflow" {
  name               = "${var.project_name}-airflow-${var.environment}"
  description        = "Rôle d'exécution des DAGs Airflow"
  assume_role_policy = data.aws_iam_policy_document.airflow_assume_role.json
}

data "aws_iam_policy_document" "airflow_datalake" {
  statement {
    sid       = "ListBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [aws_s3_bucket.datalake.arn]
  }

  statement {
    sid    = "ReadWriteObjects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["${aws_s3_bucket.datalake.arn}/*"]
  }
}

resource "aws_iam_policy" "airflow_datalake" {
  name        = "${var.project_name}-airflow-datalake-${var.environment}"
  description = "Lecture et écriture dans le data lake uniquement"
  policy      = data.aws_iam_policy_document.airflow_datalake.json
}

resource "aws_iam_role_policy_attachment" "airflow_datalake" {
  role       = aws_iam_role.airflow.name
  policy_arn = aws_iam_policy.airflow_datalake.arn
}
