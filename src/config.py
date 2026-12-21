"""Configuration centralisée, lue depuis les variables d'environnement."""

import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    datalake_bucket: str
    aws_region: str
    aws_endpoint_url: str | None
    bodacc_api_url: str

    @classmethod
    def from_env(cls) -> "Settings":
        return cls(
            datalake_bucket=os.environ["DATALAKE_BUCKET"],
            aws_region=os.getenv("AWS_DEFAULT_REGION", "eu-west-3"),
            # Vide ou absent : on vise le vrai AWS. Renseigné : LocalStack.
            aws_endpoint_url=os.getenv("AWS_ENDPOINT_URL") or None,
            bodacc_api_url=os.environ["BODACC_API_URL"],
        )


def bronze_key(source: str, partition_date: str, filename: str) -> str:
    """Chemin d'un fichier en bronze, partitionné par date.

    Exemple : bronze/bodacc/date=2026-12-21/annonces.json
    Relancer sur la même date réécrit le même chemin, donc pas de doublon.
    """
    return f"bronze/{source}/date={partition_date}/{filename}"
