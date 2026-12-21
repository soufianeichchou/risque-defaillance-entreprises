import pytest

from src.config import Settings, bronze_key


def test_bronze_key_est_partitionne_par_date():
    assert (
        bronze_key("bodacc", "2026-12-21", "annonces.json")
        == "bronze/bodacc/date=2026-12-21/annonces.json"
    )


def test_settings_localstack(monkeypatch):
    monkeypatch.setenv("DATALAKE_BUCKET", "bucket-test")
    monkeypatch.setenv("BODACC_API_URL", "https://example.org/api")
    monkeypatch.setenv("AWS_ENDPOINT_URL", "http://localstack:4566")

    settings = Settings.from_env()

    assert settings.datalake_bucket == "bucket-test"
    assert settings.aws_endpoint_url == "http://localstack:4566"


def test_settings_vrai_aws_si_endpoint_vide(monkeypatch):
    monkeypatch.setenv("DATALAKE_BUCKET", "bucket-test")
    monkeypatch.setenv("BODACC_API_URL", "https://example.org/api")
    monkeypatch.setenv("AWS_ENDPOINT_URL", "")

    assert Settings.from_env().aws_endpoint_url is None


def test_settings_bucket_obligatoire(monkeypatch):
    monkeypatch.delenv("DATALAKE_BUCKET", raising=False)
    monkeypatch.setenv("BODACC_API_URL", "https://example.org/api")

    with pytest.raises(KeyError):
        Settings.from_env()
