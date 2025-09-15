# Multi-stage container for building and running Crush with podman/docker
# Uses Arch Linux base like arch.Containerfile for parity.

#############
# Builder
#############
FROM --platform=linux/amd64 archlinux:base-devel AS builder

RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm \
    openssl \
    pkgconf \
    cmake \
    dbus \
    systemd-libs \
    libssh2 \
    zlib \
    protobuf \
    ca-certificates \
    wget \
    curl \
    tar \
    gzip \
    rustup && \
    update-ca-trust

# Install Rust stable toolchain
RUN rustup install stable && \
    rustup default stable

ENV CARGO_HOME=/usr/local/cargo
ENV PATH=$CARGO_HOME/bin:$PATH

WORKDIR /workspace

# Dependency layer for caching
FROM builder AS deps

COPY Cargo.toml Cargo.lock ./
COPY signature/Cargo.toml ./signature/
COPY ordered_map/Cargo.toml ./ordered_map/
COPY test_finder/Cargo.toml ./test_finder/

# Minimal sources for local crates used during build
COPY signature/src ./signature/src
COPY ordered_map/src ./ordered_map/src

# Provide dummy roots so workspace resolves
RUN mkdir -p src test_finder/src && \
    echo "fn main() {}" > src/main.rs && \
    echo "// dummy" > test_finder/src/lib.rs

# Pre-build local crates for cache warmup
RUN cargo build --release -p signature -p ordered_map

# App build with cached target
FROM builder AS app
COPY --from=deps /workspace/target /workspace/target
COPY . .
RUN cargo build --release --workspace

#############
# Runtime
#############
FROM --platform=linux/amd64 archlinux:base AS runtime

# Install minimal runtime libs required by the binary
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm \
    openssl \
    dbus \
    systemd-libs \
    libssh2 \
    zlib \
    ca-certificates && \
    pacman -Scc --noconfirm && \
    rm -rf /var/cache/pacman/pkg/*

RUN update-ca-trust || true

COPY --from=app /workspace/target/release/crush /usr/local/bin/crush

# Optional: set a sane default locale hint; tests may set LANG explicitly
ENV LANG=C.UTF-8

WORKDIR /work
ENTRYPOINT ["/usr/local/bin/crush"]
CMD ["-h"]

# Usage examples:
# Build:   podman build -f crush.Containerfile -t crush:dev .
# Run:     podman run --rm -it -v "$PWD":/work:Z crush:dev
# Shell:   podman run --rm -it --entrypoint /bin/bash crush:dev

