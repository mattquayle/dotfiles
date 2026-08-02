# Development Environment

This context names the portable and platform-specific parts of the personal development environment shared across machines and development containers.

## Language

**Target**:
A role-based environment identity whose configuration remains stable when the underlying physical machine is replaced. Current Targets are `mac`, `dgx`, `wsl`, and `container`.
_Avoid_: Hostname, device, machine profile

**Profile**:
A reusable capability bundle assigned to one or more Targets. The initial Profiles are `portable-core` for every Target and `workstation` for persistent-machine capabilities.
_Avoid_: Target, operating system, machine

**Portable Core**:
The Profile guaranteed on every Target, containing version-pinned portable tools and non-secret interactive configuration.
_Avoid_: Dotfiles, base image, complete development environment

**Project Toolchain**:
The project-owned languages, CUDA version, dependencies, build tools, and services needed to develop one project. It composes with the Portable Core but is not selected or pinned by this repository.
_Avoid_: Portable Core, global toolset, Host Layer

**Development Image**:
The project-owned container image that combines one Project Toolchain with the Portable Core. A cross-launch project defines it once and uses the same definition through Dev Containers, Docker Compose, and direct Docker.
_Avoid_: Portable Core, shared dotfiles base image, production image

**Installer Carrier**:
A public, multi-architecture OCI image pinned by digest that carries only the Portable Core installer and its locked source snapshot into a project-owned Development Image. It is an immutable build adapter, not an image ancestry or runtime environment.
_Avoid_: Development Image, shared base image, downloaded install script, credentialed artifact

**Consumption Mode**:
One of two exclusive ways a project receives the Portable Core: a Dev-Container-only project uses the Feature, while a cross-launch project uses a Development Image built from the Installer Carrier. A project never declares both.
_Avoid_: Launch mechanism, mixed Feature and Carrier configuration, automatic mode switching

**Development Environment Manifest**:
The visible, versioned `dev-environment.yaml` file at a project root that contains only its Secret Requests and Capability Requests. Image, toolchain, service, port, and GPU configuration remain in native container files.
_Avoid_: Hidden policy file, container orchestrator, private entitlement mapping

**Workspace Service**:
The Compose service named `workspace` that supplies the shared runtime topology for a cross-launch project. Dev Containers attach to it; direct Docker reuses its Development Image but guarantees only a single-container path.
_Avoid_: Development Image, duplicated Dev Container runtime, full direct-Docker orchestration

**Development State**:
Per-repository, per-Target persistent shell history, XDG state, and disposable caches mounted separately from the Container User's home. It excludes secrets and Codex authentication and may be used by secretless native sessions.
_Avoid_: Persistent home directory, Project Toolchain data, Codex Session, shared cross-project cache

**Workspace**:
The single repository checkout mounted at `/workspace` inside every Development Image, independent of its host path or launch mechanism.
_Avoid_: Host checkout path, repository-named container path, multi-repository home mount

**Container User**:
A project-selected non-root account declared as the Development Image's final user and given the Portable Core. Its name is stable within a project; Dev Containers adapt its numeric identity, Linux and WSL brokered builds map it to the host, and macOS Docker Desktop retains the image default.
_Avoid_: Fixed `dev` user, root user, host account

**Host Account**:
The operating-system user attached to a long-lived Target, including its username and home directory. A Host Account may differ between Targets without changing the Developer Identity.
_Avoid_: Developer Identity, Container User

**Developer Identity**:
The portable personal identity shared across Targets, including Git authorship and non-secret development preferences.
_Avoid_: Host Account, credentials, secrets

**Headless Target**:
A Target used through a remote terminal without owning a graphical session. `dgx` is headless by default.
_Avoid_: Workstation with an unused monitor, graphical Target

**Host Layer**:
The native operating-system prerequisites and integrations outside the Portable Core, including GUI applications, terminal rendering, fonts, and native clipboard providers.
_Avoid_: Portable Core, complete host management

**Compatibility Exception**:
A documented Target-specific departure from exact Portable Core behavior where the platform cannot or should not provide the common behavior.
_Avoid_: Untracked drift, arbitrary customization

**Interactive Shell**:
The user-facing command shell provided consistently across Targets. Zsh is the Interactive Shell; Bash remains a script and bootstrap dependency.
_Avoid_: `/bin/sh`, project entrypoint, login-script interpreter

**Native Support**:
A compatibility guarantee that a Target builds and runs on its declared CPU and operating-system architecture without cross-architecture emulation.
_Avoid_: Emulated support, cross-compilation guarantee

**Secret Trust Domain**:
A coarse Bitwarden Secrets Manager Project grouped by credential risk and purpose. The initial domains are `developer-core`, `package-publishing`, and `project-private`; repository-level access is enforced separately by the host broker.
_Avoid_: Source-code project, per-repository vault, container entitlement

**Secret Request**:
A public, value-free repository declaration of a logical secret alias, purpose, required or optional status, `runtime` or `build` phase, injection shape, and fixed container destination. A Secret Request contains no vault identifiers, host paths, commands, defaults, or authorization.
_Avoid_: Secret value, Bitwarden mapping, entitlement, checked-in environment file

**Secret Entitlement**:
A host-local, unsynchronized grant binding a registered checkout identity, canonical Git origin, Source Trust policy, and exact request digest to private vault mappings. A new checkout, changed origin, changed request digest, or rebuilt host requires deliberate approval again.
_Avoid_: Repository manifest, Bitwarden project membership, approval of arbitrary repositories

**Source Trust**:
A host-local policy identifying checkout refs permitted to reuse a Secret Entitlement as their commits change. Unknown refs, forks, detached commits, and dirty worktrees are secretless unless granted one-session approval bound to their exact commit and working-tree digest.
_Avoid_: Secret Entitlement, repository ownership, assumption that all local code is trusted

**Secret Broker**:
The trusted host-side launcher that resolves approved Secret Requests through private mappings, retrieves only those values from Bitwarden, injects them into a Development Container, and cleans them up. It never gives a container the Bitwarden machine token or state directory.
_Avoid_: Container-side `bws`, checked-in secret loader, general environment exporter

**Brokered Session**:
A development-container session started through the Secret Broker and therefore eligible for approved secrets and capabilities. A session started directly through native container tooling is intentionally secretless.
_Avoid_: Every container invocation, privileged container, implicit credential sharing

**Machine Identity**:
A named, read-only Bitwarden machine account and expiring access token assigned to exactly one long-lived Target. Mac and WSL initially read all Secret Trust Domains; DGX reads `developer-core` and `project-private`, but not `package-publishing`.
_Avoid_: Developer Identity, shared host token, container identity

**Secret Materialization**:
A Secret Broker's session-scoped representation of an approved value. Prefer an individually mounted read-only file; use a container- or service-scoped environment variable only when required by the consumer. Remove materializations when the container stops and sweep stale broker-owned files before the next launch.
_Avoid_: Persisted dotfile, image layer, global shell environment, Bitwarden token

**Build Secret**:
A build-phase Secret Request materialized only through a BuildKit secret mount. It may not use build environment variables, Dockerfile `ARG` or `ENV`, image layers, or exported caches, and receives the same checkout and request-digest approval as a runtime secret.
_Avoid_: Runtime secret, build argument, image credential, cached package token

**Capability Request**:
A public repository request for a non-value credential capability such as `ssh-agent`, with explicit required or optional status. Approval is part of the Secret Entitlement; unavailable required capabilities stop before startup, while omitted optional capabilities are reported.
_Avoid_: Secret Request, GPU access, implicit socket mount, shared cross-host private key

**Codex Session**:
A refreshable Codex login stored in a private persistent volume scoped to one approved repository on one Target. Codex is installed everywhere, but a new or unapproved repository remains logged out and receives no shared host authentication state.
_Avoid_: Secret Materialization, shared container auth volume, image credential, Bitwarden secret

**Browser Handoff**:
An approved capability that opens host-local allowlisted HTTP(S) origins automatically for trusted source. Unknown origins require host confirmation; untrusted source and plain DGX SSH receive a clickable link instead of automatic opening.
_Avoid_: General host command execution, arbitrary URI handler, guaranteed GUI on a Headless Target

**Bootstrap Credential**:
The non-retrievable Bitwarden access token for one Machine Identity. Its working copy lives in macOS Keychain, Windows Credential Manager for WSL, or a validated OS-backed encrypted store on DGX; its recovery copy lives in Bitwarden Password Manager. No plaintext fallback is permitted.
_Avoid_: Vault secret, shared machine token, dotfile, container input

**Credential Rotation**:
The overlap-first replacement of an expiring credential: create, install, test, then revoke. Machine tokens initially expire after 90 days. Suspected host compromise rotates everything its Machine Identity could retrieve; suspected container compromise follows that container's Secret Entitlement and exposed capabilities.
_Avoid_: In-place token overwrite, revocation before verification, rotating the entire vault indiscriminately

**Access Record**:
A host-local, metadata-only broker log retained for 90 days. It records time, Target, registered checkout, request digest, logical aliases and capabilities, outcome, and cleanup failures, but never values, vault identifiers, injected environments, or command output.
_Avoid_: Bitwarden audit log, secret-bearing debug log, permanent activity history

**Recovery Snapshot**:
An immediately encrypted, offline Secrets Manager export taken after structural changes and at least quarterly, with a twice-yearly restore drill. It restores vault data only; Machine Identities, Bootstrap Credentials, Secret Entitlements, and Codex Sessions are recreated deliberately.
_Avoid_: Git-tracked export, live authorization backup, plaintext cloud-synced file

**Human Administrator**:
The MFA- or passkey-protected Bitwarden user session that alone creates, edits, assigns, exports, and recovers secrets initially. Machine Identities, Nix activation, bootstrap automation, and Development Containers never receive this administrative authority.
_Avoid_: Machine Identity, automated vault writer, shared administrator session
