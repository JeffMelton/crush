# Multi-stage build for Crush Shell on Manjaro Linux
# Produces standalone binary for Manjaro x86_64

# Stage 1: Base builder with Rust toolchain and system dependencies
FROM --platform=linux/amd64 archlinux:base-devel AS base-builder

# Install additional system dependencies for building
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
    wget \
    curl \
    tar \
    gzip \
    rustup

# Install Rust toolchain
RUN rustup install stable && \
    rustup default stable && \
    rustup --version && \
    cargo --version && \
    rustc --version

ENV CARGO_HOME=/usr/local/cargo
ENV PATH=$CARGO_HOME/bin:$PATH

WORKDIR /workspace

# Stage 2: Dependency builder for caching
FROM base-builder AS dependency-builder

# Copy workspace structure and Cargo files for dependency caching
COPY Cargo.toml Cargo.lock ./
COPY signature/Cargo.toml ./signature/
COPY ordered_map/Cargo.toml ./ordered_map/
COPY test_finder/Cargo.toml ./test_finder/

# Copy actual sources for proc-macro and local libs used at compile time
COPY signature/src ./signature/src
COPY ordered_map/src ./ordered_map/src

# Provide dummy targets for the root bin and test_finder so workspace loads
RUN mkdir -p src test_finder/src && echo "fn main() {}" > src/main.rs && echo "// dummy" > test_finder/src/lib.rs

# Build only the local crates needed at compile-time to cache their deps
RUN cargo build --release -p signature -p ordered_map

# Stage 3: Application builder
FROM base-builder AS app-builder

# Reuse cached target from dependency-builder
COPY --from=dependency-builder /workspace/target /workspace/target

# Copy full source
COPY . .

# Build the application with cached dependencies
RUN cargo build --release --workspace

# Final Stage: Binary packager
FROM --platform=linux/amd64 archlinux:base-devel AS binary-packager

WORKDIR /output

# Copy binary from builder
COPY --from=app-builder /workspace/target/release/crush /output/crush

# Set executable permissions
RUN chmod +x /output/crush

# Default command to display build artifact
CMD ["sh", "-c", "echo 'Build complete. Binary is available at /output/crush'"]
