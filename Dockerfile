# Use the upstream teapawt checkout as the build context.
FROM rust:1-trixie AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
    clang cmake libclang-dev pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY vendor/ vendor/
COPY src/ src/
RUN cargo build --locked --release --bin teapot --bin import-accounts

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --create-home --home-dir /app teapot

WORKDIR /app
COPY --from=build /src/target/release/teapot /src/target/release/import-accounts /usr/local/bin/
COPY public/ public/
COPY config/teapot.example.toml config/
COPY LICENSE ./
USER teapot
EXPOSE 8080
CMD ["teapot"]
