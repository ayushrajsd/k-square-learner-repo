"""App settings, read from environment variables.

In production the same image runs everywhere; only these values change.
"""

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_env: str = "dev"
    database_url: str = "postgresql://claims:claims@localhost:5432/claims"
    # Demo-only switch used in class to show Kubernetes restarting a crashed app.
    enable_crash_endpoint: bool = False


settings = Settings()
