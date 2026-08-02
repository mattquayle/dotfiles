# Composable development-container delivery

## Decision

Use a **Nix flake container profile as the canonical payload**, delivered through two thin adapters:

1. Publish a public, versioned **Dev Container Feature** as the preferred adapter for `devcontainer.json` users.
2. Publish the same Feature bundle's idempotent installer as a **Dockerfile build adapter** for projects launched with Docker Compose or direct `docker` commands.

The installer should bootstrap a non-daemon Nix installation, build the repository's architecture-specific container Home Manager configuration from its locked flake, and activate it for a named non-root development user. The Dev Container Feature and Dockerfile adapter must call the same installer rather than independently reimplementing setup.

Do **not** make a shared OCI base image the contract. An optional prebuilt reference image can improve onboarding and exercise the configuration in CI, but projects must remain able to start from Ubuntu, an NVIDIA CUDA image, or another project-owned base. Do **not** treat a Home Manager activation package alone as a delivery mechanism: it is the reproducible payload, but it does not bootstrap Nix, select the target user, or integrate with container builders.

This is a hybrid because no one candidate spans all three launch paths. Dev Container Features are intentionally installed by a tool implementing the Dev Container specification, while Compose and direct Docker natively build Dockerfiles. The Dev Container project explicitly documents Features as reusable installation/configuration units, but says a supporting Dev Container tool is required; the Compose Build Specification instead defines a Dockerfile build context as its native extension point ([Dev Container Features](https://github.com/devcontainers/features), [Compose Build Specification](https://docs.docker.com/reference/compose-file/build/)).

## Why this is the route

The desired composition order is:

```text
project-owned Ubuntu/CUDA/language base
  + public dotfiles installer adapter
  + locked Nix/Home Manager container profile
  + project-owned toolchain and dependencies
  + runtime-only credentials and GPU access
```

That order preserves the previously chosen ownership boundary: this repository supplies the universal developer core, while each project chooses CUDA, Python, Node, Rust, services, and dependencies. It also gives Dev Containers, Compose, and direct Docker the same resulting profile without requiring them to use the same launcher.

Home Manager supports standalone flake configurations on generic Linux and exposes `home-manager.lib.homeManagerConfiguration`; flake inputs are not updated automatically, so the committed lock file remains the version boundary ([Home Manager standalone setup](https://nix-community.github.io/home-manager/nix-flakes/standalone.html)). A configuration build produces an `activate` script, which makes the Home Manager result suitable as the payload behind an installer ([Home Manager activation internals](https://nix-community.github.io/home-manager/internals/activation.html)).

## Candidate comparison

| Candidate | Ubuntu/CUDA base composition | Dev Containers | Compose/direct Docker | ARM64 + x86-64 | Pinning | Main cost |
|---|---|---|---|---|---|---|
| Shared OCI base image | Poor: Dockerfiles have one final ancestry, so a project must choose this base or reproduce/copy it into its own base | Excellent | Excellent | Good if published as a multi-platform manifest | Excellent by image digest | Couples projects to one OS/CUDA ancestry; duplicates image variants |
| Dev Container Feature | Excellent: designed to install atop an existing image, subject to the Feature's declared distro support | Excellent | None by itself; requires a Dev Container implementation | Good when the installer handles both architectures | Excellent with an exact Feature digest/lock file plus `flake.lock` | Feature build/install overhead; root-time portability work |
| Home Manager activation artifact | Good after Nix and a user exist | Indirect | Indirect | Excellent through per-system flake outputs | Excellent through Nix store paths and `flake.lock` | Not a bootstrap or distribution interface; activation is user/home-sensitive |
| Versioned composable installer | Excellent for supported Debian/Ubuntu-derived bases | Good when wrapped as a Feature | Excellent in a Dockerfile used by Compose/direct Docker | Good with explicit architecture dispatch | Excellent only if every download and source revision is verified | More installer maintenance and a larger build layer |

### Shared OCI base image

A multi-platform OCI image is convenient: one manifest list can point at `linux/amd64` and `linux/arm64` variants, and Docker selects the matching variant at pull time ([Docker multi-platform builds](https://docs.docker.com/build/building/multi-platform/)). Pinning the image by digest identifies immutable content ([Docker image pull by digest](https://docs.docker.com/reference/cli/docker/image/pull/)). It is therefore useful as a smoke-test/reference image and possibly as the default for projects with no specialized base.

It is not the right canonical interface. A CUDA project should generally begin with the project-selected NVIDIA CUDA image so that its CUDA user-space stack and runtime constraints remain coherent. NVIDIA documents that official CUDA base images already contain the relevant runtime environment variables and CUDA/driver constraints; GPU devices and host driver libraries are injected at runtime by NVIDIA Container Toolkit ([NVIDIA specialized container configuration](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/docker-specialized.html), [NVIDIA Container Toolkit architecture](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/arch-overview.html)). Making the dotfiles image the base would either take that choice away or require a matrix of dotfiles images for CUDA versions and distributions.

### Dev Container Feature

This is the best project-facing interface for spec-aware tools. A Feature is a self-contained `devcontainer-feature.json` plus `install.sh`, and can be published as an OCI artifact in a public registry ([authoring a Feature](https://containers.dev/guide/author-a-feature)). The specification permits Features on any base image while allowing an implementation to restrict its supported distro subset, so the initial contract can honestly be “Debian/Ubuntu-derived Linux, including compatible NVIDIA CUDA bases” rather than pretending to support Alpine or every distribution ([Features specification](https://github.com/devcontainers/spec/blob/main/docs/specs/devcontainer-features.md#dev-container-feature-properties)).

Feature scripts run as root during image build and receive `_REMOTE_USER`, `_CONTAINER_USER`, and both users' home directories. That is exactly the information needed to create `/nix`, realize the immutable profile, and activate user configuration without requiring `sudo` in the resulting container ([Features user variables and execution](https://github.com/devcontainers/spec/blob/main/docs/specs/devcontainer-features.md#user-environment-variables)). The installer should finish with a non-root developer user and should not require privileged container runtime operation.

Use an exact Feature release and commit `.devcontainer-lock.json`. The reference CLI creates the lock file by default, pins resolved Feature content, and supports `--frozen-lockfile` ([Dev Container CLI](https://github.com/devcontainers/cli)). Independently, the bundled flake must pin Nixpkgs, Home Manager, Codex, Herdr, plugins, and all other portable tools. The Feature's identity pins the bootstrap logic; `flake.lock` pins its payload.

### Nix/Home Manager activation artifact

This should be the single source of truth for tool versions and configuration, not a separately published opaque installer payload. Define explicit Linux outputs for `x86_64-linux` and `aarch64-linux`, with a container-specific Home Manager module that embeds immutable configuration files rather than out-of-store links.

Nix's official single-user installation is sufficient in a container and avoids a daemon, but creating `/nix` requires root when it does not already exist ([Nix binary installation](https://nix.dev/manual/nix/2.18/installation/installing-binary.html)). Build the closure as root during the image build, then run Home Manager activation for the target user. The final interactive user only needs read/execute access to `/nix/store`; it should not need permission to mutate the store. This keeps runtime privileges low and makes an accidentally modified container disposable.

An activation output cannot stand alone because it assumes a compatible Nix store and a concrete home directory. It also does not solve Docker-layer creation, user discovery, or base-image prerequisites. Those responsibilities remain in the shared installer.

### Composable installer

The installer is the compatibility seam, not a second configuration system. It should:

- fail on unsupported OS families and map `amd64`/`x86_64` to `x86_64-linux`, and `arm64`/`aarch64` to `aarch64-linux`;
- accept an explicit target username/home, with Dev Container environment variables as one input adapter;
- install only the minimal bootstrap packages required on supported Ubuntu/Debian images;
- install a pinned Nix release with a verified hash or use an installer artifact pinned by digest;
- realize the container Home Manager output from the bundled, locked source snapshot;
- activate immutable configuration for the target user and expose the resulting profile on `PATH` for login and non-login shells;
- be idempotent, non-interactive, and leave no package-manager caches or source checkout in the final layer.

For direct Docker, a project derives its image with a short Dockerfile that copies or fetches the versioned adapter and invokes it. Compose points its service `build` at that Dockerfile; the Compose specification supports ordinary Dockerfile contexts as well as named additional image contexts when a project later wants more advanced layer reuse ([Compose Build Specification](https://docs.docker.com/reference/compose-file/build/)). “Direct Docker” therefore means `docker build` followed by `docker run`, not mutating an arbitrary already-running container.

## Operational constraints

### Caching and build time

Put the dotfiles installation before project source and project dependencies so changes to application code do not invalidate the expensive Nix layer. Docker invalidates a changed layer and every downstream layer; stable, expensive work belongs early ([Docker build cache](https://docs.docker.com/build/cache/)). Use BuildKit cache mounts for Nix download/build caches where feasible, and publish external build cache from CI for both architectures. Docker documents cache mounts and registry-backed `cache-from`/`cache-to` as reusable across otherwise ephemeral builders ([Docker cache optimization](https://docs.docker.com/build/cache/optimize/)).

The release pipeline should build ARM64 natively on the DGX Spark and AMD64 natively in CI or on the Windows/WSL host when practical. Docker supports QEMU emulation, but explicitly warns that compute-heavy compilation and compression are much slower under emulation ([Docker multi-platform build strategies](https://docs.docker.com/build/building/multi-platform/#strategies)).

### Image size

Keeping Nix in the final development image duplicates some libraries already supplied by Ubuntu/CUDA. That is the price of exact portable versions and in-container Codex/Herdr. Limit the closure to the portable core, avoid GUI/font packages in the container module, remove Nix build roots and temporary sources, and measure compressed per-architecture image size in CI.

An optional prebuilt tooling/carrier image could later let Dockerfiles `COPY --from` a prepared closure, but this is an optimization to prototype after the basic installer works. It risks coupling absolute store paths, activation behavior, and user metadata to the carrier and should not become a second source of truth.

### User and UID/GID mapping

Use a named non-root development user in every supported base. For Dev Container consumers, set `remoteUser`/`containerUser` and leave Linux `updateRemoteUserUID` enabled. The specification defines this optional pre-creation image update specifically to match the local UID/GID and avoid bind-mount permission problems ([Dev Container users and UID/GID synchronization](https://github.com/devcontainers/spec/blob/main/docs/specs/devcontainer-reference.md#users)).

Compose and direct Docker do not provide that Dev Container behavior automatically. Their adapter must document one supported pattern: pass host UID/GID as build arguments when building a local derived image, then run as that named user. This can fragment the last user-adjustment layer per host, so keep all expensive root-owned Nix layers before it. Avoid making `/nix/store` owned by the mutable development UID; otherwise UID remapping can make the store inconsistent. Writable state such as Codex session data, shell history, and caches belongs under the target home on a volume or bind mount.

### CUDA and GPU access

Do not install CUDA or NVIDIA drivers in the dotfiles profile. CUDA remains project-owned in the base image; the driver and NVIDIA Container Toolkit remain host-owned. At runtime, direct Docker uses `--gpus`, while Compose/Dev Container project configuration requests the GPU. NVIDIA states that the host needs a compatible driver while the CUDA toolkit itself need not be installed on the host ([NVIDIA Container Toolkit installation prerequisites](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)). Current Toolkit platform documentation includes both AMD64 and ARM64 support for Ubuntu 22.04 and 24.04, matching the DGX/WSL direction ([NVIDIA supported platforms](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/supported-platforms.html)).

Every chosen CUDA base tag still needs CI verification for the intended architecture; a generic multi-platform dotfiles artifact does not imply that every upstream CUDA tag is multi-platform.

### Exact pinning and updates

Pin at all mutable boundaries:

- dotfiles release/commit and its `flake.lock`;
- Feature OCI manifest through `.devcontainer-lock.json` with frozen-lockfile checks;
- Docker base images by multi-platform digest, retaining a readable version tag alongside the digest in Dockerfiles;
- Nix bootstrap artifact by release and checksum;
- any binary cache public key and URL.

Digest pinning deliberately stops automatic security updates, so use an explicit update workflow that refreshes pins, builds both architectures, tests Ubuntu and representative CUDA bases, and then publishes a new Feature version. Docker calls out this security-update tradeoff directly ([Docker image pull by digest](https://docs.docker.com/reference/cli/docker/image/pull/#pull-an-image-by-digest-immutable-identifier)).

### Public-safe operation

The Feature, installer, flake source, binary cache, and optional reference image must be usable anonymously and contain no credentials. Builds must not require Bitwarden, Codex, GitHub, SSH, npm, or registry secrets. Docker warns that build arguments and environment variables persist in images and prescribes BuildKit secret or SSH mounts for the exceptional case where a build genuinely needs private material ([Docker build secrets](https://docs.docker.com/build/building/secrets/)). For this public core, avoid even those exceptional private build dependencies.

Credentials are injected only when the container starts, through the separate secrets design. Do not bake shell history, host paths, machine identifiers, Git credentials, or Bitwarden access tokens into Home Manager outputs, Nix derivations, image labels, or layers. Public configuration may declare expected secret *names* and runtime mount locations, never values.

## Acceptance criteria for the later implementation

The delivery design is validated when one public release revision can:

1. Build and smoke-test the same portable tool versions on `linux/amd64` and `linux/arm64`.
2. Install through a pinned Feature on a plain Ubuntu base and a representative NVIDIA CUDA Ubuntu base.
3. Produce the same profile through a minimal Dockerfile invoked by both `docker build` and `docker compose build`.
4. Run as a non-root user with working bind-mounted workspace permissions, a writable home, and a root-owned/read-only Nix store at runtime.
5. Start without secrets, then accept only explicitly mounted/forwarded runtime credentials.
6. Demonstrate that changing project source does not rebuild the Nix tooling layer and that an unchanged release reuses remote cache on both architectures.
7. Show provenance: dotfiles commit, Feature manifest digest, base-image digest, `flake.lock`, and reported versions for the portable core.

## Remaining decisions exposed by this research

- Select the exact supported Ubuntu releases and representative CUDA base tags.
- Decide whether the Nix bootstrap uses the official installer or a separately pinned container-oriented installer after a small compatibility prototype.
- Define the container username/home contract and the exact Compose/direct-Docker UID mapping adapter.
- Decide whether a public Nix binary cache is warranted initially or only after measured build performance.
- Design the independent runtime secret-injection contract; it must not change the build-time delivery mechanism above.
