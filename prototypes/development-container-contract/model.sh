#!/usr/bin/env bash

# Pure rendering functions for the throwaway contract prototype. These
# functions inspect only their arguments and write a representation to stdout.

contract_title() {
  case "$1" in
    native) printf '%s' 'Native adapters' ;;
    unified) printf '%s' 'Unified development Dockerfile' ;;
    generated) printf '%s' 'Generated native adapters' ;;
  esac
}

contract_summary() {
  case "$1" in
    native)
      printf '%s' 'Feature for Dev Containers, installer Dockerfile for Compose/direct Docker'
      ;;
    unified)
      printf '%s' 'One project-owned Dockerfile consumed unchanged by all three launch paths'
      ;;
    generated)
      printf '%s' 'One custom manifest rendered into Dev Container, Compose, and Docker inputs'
      ;;
  esac
}

project_base() {
  case "$1" in
    ubuntu) printf '%s' 'ubuntu:24.04@sha256:<project-pin>' ;;
    cuda) printf '%s' 'nvidia/cuda:<project-cuda>-devel-ubuntu24.04@sha256:<project-pin>' ;;
  esac
}

render_tree() {
  local contract=$1
  case "$contract" in
    native)
      cat <<'EOF'
.devcontainer/devcontainer.json       feature + editor integration
.devcontainer/devcontainer-lock.json resolved Feature digest
Dockerfile.dev                        project toolchain + installer adapter
compose.yaml                          service/runtime definition
dev-environment.yaml                  secrets and capabilities only
EOF
      ;;
    unified)
      cat <<'EOF'
Dockerfile.dev                        sole image/toolchain definition
compose.yaml                          workspace runtime and services
.devcontainer/devcontainer.json       attaches to Compose workspace
dev-environment.yaml                  secrets and capabilities only
EOF
      ;;
    generated)
      cat <<'EOF'
dev-environment.yaml                  base, toolchain, runtime, secrets
.generated/devcontainer.json          generated, private/ignored
.generated/compose.yaml               generated, private/ignored
.generated/Dockerfile.dev             generated, private/ignored
EOF
      ;;
  esac
}

render_core_snippet() {
  local contract=$1
  local project=$2
  local base
  base=$(project_base "$project")

  case "$contract" in
    native)
      cat <<EOF
# .devcontainer/devcontainer.json
"features": {
  "ghcr.io/mattquayle/features/portable-core:1": { "user": "dev" }
}
# .devcontainer/devcontainer-lock.json pins the resolved OCI digest.

# Dockerfile.dev, used by Compose and direct Docker
FROM ${base}
COPY --from=ghcr.io/mattquayle/portable-core-installer:1@sha256:<pin> \\
  /installer /opt/portable-core
RUN /opt/portable-core/install --user dev
EOF
      ;;
    unified)
      cat <<EOF
# Dockerfile.dev, referenced by every launch path
FROM ${base}
ARG DEV_USER=dev

# Project-owned packages and language/CUDA toolchain go here.

COPY --from=ghcr.io/mattquayle/portable-core-installer:1@sha256:<pin> \\
  /installer /opt/portable-core
RUN /opt/portable-core/install --user "\$DEV_USER"
USER \${DEV_USER}
WORKDIR /workspace

# Project dependency step when the optional build request is granted.
RUN --mount=type=secret,id=npm-token,target=/run/secrets/npm-token,required=false \\
  <project-owned private dependency install command>
EOF
      ;;
    generated)
      cat <<EOF
# dev-environment.yaml
image:
  base: ${base}
  user: dev
portableCore: 1@sha256:<pin>
toolchain:
  commands:
    - <project-owned installation command>
EOF
      ;;
  esac
}

render_runtime_snippet() {
  local project=$1
  cat <<'EOF'
# compose.yaml
services:
  workspace:
    build:
      context: .
      dockerfile: Dockerfile.dev
    volumes:
      - .:/workspace
      - development-state:/var/dev-state
EOF
  if [[ $project == cuda ]]; then
    cat <<'EOF'
    deploy:
      resources:
        reservations:
          devices:
            - capabilities: [gpu]
EOF
  fi
  cat <<'EOF'
volumes:
  development-state:

# .devcontainer/devcontainer.json
"dockerComposeFile": "../compose.yaml",
"service": "workspace",
"workspaceFolder": "/workspace"
EOF
}

render_request_snippet() {
  cat <<'EOF'
# dev-environment.yaml, public and value-free
version: 1
secrets:
  - alias: npm.read-token
    purpose: install private project dependencies
    required: false
    phase: build
    inject: file
    target: npm-token
  - alias: vendor.api-token
    purpose: use the vendor development API
    required: false
    phase: runtime
    inject: env
    target: VENDOR_API_TOKEN
capabilities:
  - name: ssh-agent
    required: false
  - name: codex-session
    required: false
  - name: browser-handoff
    required: true
EOF
}

render_launch() {
  local launcher=$1
  local project=$2
  case "$launcher" in
    devcontainer)
      cat <<EOF
dotdev devcontainer up

The host broker approves requests and starts the container. The editor attaches
to the resulting workspace. Browser Handoff is available inside its terminal.
EOF
      ;;
    compose)
      cat <<EOF
dotdev compose up workspace

The broker supplies a private Compose override outside the checkout. It carries
approved mounts, per-service environment, Codex volume, and capability sockets.
EOF
      ;;
    docker)
      if [[ $project == cuda ]]; then
        cat <<'EOF'
dotdev docker build --file Dockerfile.dev --tag project-dev .
dotdev docker run --gpus all --image project-dev

The broker translates the same approved requests into BuildKit secret mounts
for build and individual runtime mounts, environment, volumes, and sockets.
EOF
      else
        cat <<'EOF'
dotdev docker build --file Dockerfile.dev --tag project-dev .
dotdev docker run --image project-dev

The broker translates the same approved requests into BuildKit secret mounts
for build and individual runtime mounts, environment, volumes, and sockets.
EOF
      fi
      ;;
  esac
}

render_policy() {
  cat <<'EOF'
Source Trust: trusted refs reuse entitlements; unknown, forked, detached, or
dirty source is secretless unless its exact state receives one-session approval.

Browser Handoff: trusted source auto-opens approved HTTP(S) origins; unknown
origins prompt on the host; untrusted source receives a clickable link only.

Persistent state: Development State is separate from the immutable home and
from the entitlement-gated, per-repository Codex Session volume.

Public artifacts: Feature and Installer Carrier are credential-free, pinned by
digest, scanned, attested, accompanied by an SBOM, and built for ARM64/AMD64.
EOF
}

render_build_policy() {
  cat <<'EOF'
Accepted build input:
  RUN --mount=type=secret,id=<manifest-target> ...

Rejected before build:
  ARG TOKEN
  ENV TOKEN=...
  build-time secret environment injection
  COPY of a materialized secret or private broker directory

BuildKit mounts are supplied only by dotdev after entitlement and Source Trust
checks. The secret is absent from the image layer and exported cache.
EOF
}

render_browser_result() {
  local target=$1
  local source_trust=$2

  if [[ $source_trust == untrusted ]]; then
    printf '%s\n' 'Browser result: clickable URL only; automatic opening denied for untrusted source.'
    return
  fi

  case "$target" in
    mac) printf '%s\n' 'Browser result: approved origin opens in the macOS host browser.' ;;
    wsl) printf '%s\n' 'Browser result: approved origin opens through the Windows host bridge.' ;;
    dgx-editor) printf '%s\n' 'Browser result: approved origin opens through the supported remote-editor bridge.' ;;
    dgx-ssh) printf '%s\n' 'Browser result: plain SSH emits a prominent clickable URL.' ;;
  esac
}

render_tradeoffs() {
  case "$1" in
    native)
      cat <<'EOF'
Portable Core pins: 2 declarations, Feature lock plus installer digest
Project image definitions: 1
Native-tool fidelity: high
Custom orchestration: broker only
Main risk: Feature and Dockerfile paths can drift despite sharing an installer
EOF
      ;;
    unified)
      cat <<'EOF'
Portable Core pins: 1 declaration
Project image definitions: 1
Native-tool fidelity: high
Custom orchestration: broker only
Main risk: cross-launch projects do not consume the Feature directly
EOF
      ;;
    generated)
      cat <<'EOF'
Portable Core pins: 1 declaration
Project image definitions: 1 custom schema
Native-tool fidelity: medium
Custom orchestration: broker plus config generator
Main risk: this repo starts owning project toolchain and runtime semantics
EOF
      ;;
  esac
}
