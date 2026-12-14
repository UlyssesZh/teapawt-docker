# teapawt Docker image

The daily workflow checks the default branch of
[4cuck/teapawt](https://github.com/4cuck/teapawt) and builds, tests, and
publishes an image only if GHCR lacks a tag for that commit.

## Local build

With a checkout of teapawt, run:

```sh
docker build -f Dockerfile -t teapawt:local ../teapawt
```

## Deploy

Use the `docker-compose.yml` from this repo.
On first setup, generate a database password and copy the example configuration
from the image.

```sh
printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 32)" > .env
mkdir -p config
curl -sL https://github.com/4cuck/teapawt/raw/master/config/teapot.example.toml -o config/teapot.toml
```

Then edit `config/teapot.toml` according to the
[upstream setup instructions](https://github.com/4cuck/teapawt#configuration-and-setup).
Set `mode = "off"` under `[gifTranscoding]` because the Docker image does not include FFmpeg.
To set up accounts, put X credentials in `config/sessions.jsonl` and run:

```sh
docker compose run --rm -e TEAPOT_SESSIONS_FILE=/app/config/sessions.jsonl teapawt import-accounts migrate
```

## License

AGPL-3.0-or-later.
