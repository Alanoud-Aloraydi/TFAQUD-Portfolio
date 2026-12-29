from app.config.services import BUCKET_SETTINGS
from app.config.values import ConfigError
from app.files.bucket import Bucket


def create_bucket(config: dict, clock) -> Bucket | None:
    """The bucket of the settings or none: the database keeps the files"""
    missing = [name for name in BUCKET_SETTINGS if not config.get(name)]
    if len(missing) == len(BUCKET_SETTINGS):
        return None
    if missing:
        raise ConfigError(
            "The file bucket also needs: " + ", ".join(missing) + "."
        )
    return Bucket(
        endpoint=config["BUCKET_ENDPOINT"],
        name=config["BUCKET_NAME"],
        region=config["BUCKET_REGION"],
        key_id=config["BUCKET_ACCESS_KEY_ID"],
        secret=config["BUCKET_SECRET_ACCESS_KEY"],
        clock=clock,
    )


__all__ = ["Bucket", "create_bucket"]
