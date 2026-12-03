# syntax=docker/dockerfile:1

FROM node:22-bookworm-slim AS frontend
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY vite.config.ts tsconfig.json ./
COPY resources ./resources
COPY public ./public
RUN npm run build

FROM rust:1.100-bookworm AS rust-builder
WORKDIR /app

COPY Cargo.toml Cargo.lock build.rs ./
COPY src ./src
COPY database ./database

RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/usr/local/cargo/git \
    --mount=type=cache,target=/app/target \
    cargo build --release \
    && cp /app/target/release/laravel-rust /usr/local/bin/laravel-rust

FROM debian:bookworm-slim AS runtime
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 1000 --home-dir /app --shell /usr/sbin/nologin app

WORKDIR /app

COPY --from=rust-builder /usr/local/bin/laravel-rust /app/laravel-rust
COPY --from=frontend /app/public /app/public
COPY resources/views /app/resources/views
COPY docker/entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh /app/laravel-rust \
    && mkdir -p storage/app/public storage/logs \
    && chown -R app:app /app

USER app

ENV SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8000 \
    APP_ENV=production \
    APP_DEBUG=false

EXPOSE 8000

ENTRYPOINT ["/entrypoint.sh"]
CMD ["./laravel-rust"]
