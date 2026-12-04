# --- Stage 1: compile the CSS with the Tailwind standalone CLI ---------------
FROM python:3.12-slim AS css

ARG TARGETARCH
ARG TAILWIND_VERSION=3.4.17

WORKDIR /src
RUN set -e; \
    case "$TARGETARCH" in arm64) asset=tailwindcss-linux-arm64 ;; *) asset=tailwindcss-linux-x64 ;; esac; \
    base="https://github.com/tailwindlabs/tailwindcss/releases/download/v$TAILWIND_VERSION"; \
    python -c "import sys, urllib.request as u; u.urlretrieve(sys.argv[1], sys.argv[2])" "$base/$asset" "$asset"; \
    python -c "import sys, urllib.request as u; u.urlretrieve(sys.argv[1], sys.argv[2])" "$base/sha256sums.txt" sha256sums.txt; \
    grep " ./$asset$" sha256sums.txt | sha256sum -c -; \
    install -m 755 "$asset" /usr/local/bin/tailwindcss

COPY frontend ./frontend
WORKDIR /src/frontend
RUN tailwindcss -c tailwind.config.js -i static/src/app.css -o /out/app.css --minify

# --- Stage 2: the app ----------------------------------------------------------
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1

WORKDIR /app

COPY backend/requirements.txt backend/requirements.txt
RUN pip install --no-cache-dir -r backend/requirements.txt

COPY backend ./backend
COPY frontend ./frontend
COPY --from=css /out/app.css frontend/static/css/app.css

# manage.py lives in backend/. Media and collected static files stay in /app.
WORKDIR /app/backend
RUN SECRET_KEY=build-only python manage.py collectstatic --noinput

RUN useradd --create-home app && mkdir -p /app/media /app/private_media && chown app /app/media /app/private_media
USER app

ENTRYPOINT ["sh", "/app/backend/entrypoint.sh"]
