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

**Environment Release**:
An immutable, atomic revision that binds one exact Portable Core source and dependency graph to every qualified host and container artifact. A revision is supported only when the complete release set qualifies together.
_Avoid_: Branch head, moving tag, partially published artifact set

**Release Manifest**:
The public, non-secret identity record for an Environment Release, linking its human-readable version to exact source, dependency, artifact, software-inventory, and provenance identities.
_Avoid_: Package lock file, mutable release notes, artifact tag

**Multi-Architecture Artifact**:
A single Consumer Pin that resolves to independently qualified native variants for every supported container architecture. Its shared identity does not permit emulation or hide a missing architecture.
_Avoid_: Architecture-specific project pin, emulated compatibility, moving image tag

**Release Candidate**:
An exact revision under qualification that has not been promoted to an Environment Release. It may produce gated artifacts, but no consumer treats it as supported until the complete release set is promoted.
_Avoid_: Main branch, pre-release version range, partially supported release

**Release Qualification**:
The release-wide evidence obtainable without deploying to a personal long-lived Target, required before a Release Candidate may be promoted. It covers the exact source, dependency graph, and artifacts but does not claim successful activation on every physical host.
_Avoid_: Fleet certification, pre-release host deployment, Target Verification

**Qualification Matrix**:
The secretless hosted checks that must pass for an exact revision across every Supported Baseline before Release Promotion. It excludes personal machines and Target-local activation.
_Avoid_: Self-hosted runner fleet, periodic certification, local deployment checklist

**Release Promotion**:
The deliberate final transition that publishes the immutable identity of a fully qualified Release Candidate. Promotion never follows a branch automatically and cannot make a partial artifact set supported.
_Avoid_: Successful build, merge to main, moving latest tag

**Publishing Boundary**:
The final protected release stage that alone may publish artifacts and provenance after every qualification gate succeeds. Build and validation stages remain unable to publish.
_Avoid_: General CI permissions, stored registry credential, pull-request publisher

**Consumer Pin**:
The exact Environment Release identity selected by a Target or project, keeping source, dependencies, and artifacts from one release together. It never follows a branch, range, or moving artifact name.
_Avoid_: Update channel, latest tag, independently selected component versions

**Modified Environment**:
A long-lived Target whose editable active source differs from its Consumer Pin. It remains useful for development but is reported as unqualified until its changes belong to an Environment Release.
_Avoid_: Broken environment, supported release, unreported drift

**Update Proposal**:
A reviewable change that advances one or more dependency or artifact pins without merging, promoting, or activating them. Routine proposals may be automated, but acceptance remains a human decision.
_Avoid_: Automatic upgrade, Environment Release, background host update

**Release Application**:
The deliberate transition of one long-lived Target from its current Consumer Pin to another qualified Environment Release. Targets apply releases independently, and a failed application leaves the prior environment active.
_Avoid_: Fleet rollout, background update, Release Promotion

**Target Verification**:
The target-local result of applying an Environment Release and passing that Target's checks. It establishes success for one Target after the release is available and never gates Release Promotion.
_Avoid_: Release Qualification, fleet certification, manual release evidence

**Environment Rollback**:
The restoration of one Target's prior Consumer Pin and declarative generation without reverting Development State, secrets, project data, or other external state. It selects an existing Environment Release and never changes that release.
_Avoid_: Data restore, release rebuild, automatic deletion of local edits

**Withdrawn Release**:
An immutable Environment Release excluded from future Update Proposals because a functional, compatibility, or security defect was discovered after promotion. Existing consumers are warned but remain pinned until a human selects a replacement.
_Avoid_: Deleted release, overwritten version, automatic rollback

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

**Host Application**:
A native GUI application or operating-system integration declared for a long-lived Target but excluded from the Portable Core. Its installation source and compatibility policy are Target-specific.
_Avoid_: Portable Core package, Project Toolchain, undeclared global utility

**Windows Host Baseline**:
The deliberately small native layer managed through exact WinGet package identities: WSL2, the Managed WSL Target, PowerShell 7, WezTerm, Docker Desktop, and Hack Nerd Font. Optional applications such as VS Code and Bitwarden Desktop require explicit selection; developer command-line tools remain inside WSL.
_Avoid_: Native duplicate toolchain, blanket WinGet upgrade, implicit optional application

**Docker Host**:
The platform-owned daemon and runtime integration beneath Development Containers. Docker Desktop owns Mac and Windows/WSL operation; the existing Docker Engine and NVIDIA runtime own DGX operation outside this repository.
_Avoid_: Development Image, Portable Core, second WSL Docker daemon

**Host Bootstrap**:
The platform-native, idempotent entry point that preflights, plans, prepares Host Layer prerequisites, invokes Environment Activation, and verifies the result. The initial entry points target macOS, DGX, and Windows with WSL.
_Avoid_: Environment Activation, package update, operating-system installer

**Bootstrap Verification**:
The redacted human- and machine-readable proof that Host Bootstrap prepared the intended Target, activated it idempotently, preserved its recovery paths, and satisfied its shell, source, Docker, architecture, and credential-adapter contracts.
_Avoid_: Installation log, secret-bearing diagnostic, successful exit code without checks

**Source Checkout**:
The editable repository used by a long-lived Target, normally at `~/code/dotfiles` and exposed through the stable `~/.dotfiles` compatibility link. Home Manager may create out-of-store links from it; Development Images consume immutable snapshots instead.
_Avoid_: Nix store source, container bind mount, silently relocated checkout

**Migration Baseline**:
The exact Git revision and active Nix generation representing the last known-good Mac environment before the repository is restructured. It remains the comparison and rollback point until the migration is complete.
_Avoid_: Environment Release, backup archive, moving main branch

**Adoption Backup**:
A timestamped, permission-restricted, host-local backup created only by an explicit adoption operation before a conflicting path is replaced by managed configuration. It lives outside the repository and is never created by an ordinary bootstrap run.
_Avoid_: Automatic overwrite, Git-tracked backup, general backup system

**Administrator Boundary**:
The planned and confirmed batch of Host Bootstrap prerequisites that requires elevation. It is isolated from user-level activation, never receives secrets, never elevates non-interactively, and records a resumable checkpoint instead of initiating a reboot.
_Avoid_: Interleaved `sudo`, elevated Home Manager, automatic reboot

**Managed WSL Target**:
The non-destructively provisioned `Ubuntu-24.04` WSL2 distribution with systemd enabled that hosts the `wsl` Target. Its repositories live in the Linux filesystem, normally under `~/code`; other distributions remain untouched, and incompatible existing state requires an explicit migration.
_Avoid_: Any installed Ubuntu distribution, `/mnt/c` development checkout, automatically replaced distribution

**Environment Activation**:
The declarative transition performed by nix-darwin plus Home Manager on macOS or standalone Home Manager on Linux. It consumes an already prepared Host Layer and does not provision Windows or host hardware.
_Avoid_: Host Bootstrap, imperative installer, container startup

**Nix Runtime**:
The Determinate-owned Nix installation shared by long-lived Targets. Host Bootstrap may install it when absent, but an upstream, legacy, or unknown installation requires an explicit migration and is never uninstalled automatically.
_Avoid_: Nix configuration flake, Home Manager, automatically replaced package manager

**Compatibility Exception**:
A checked-in, testable Target-specific departure from exact Portable Core behavior where the platform cannot or should not provide the common behavior. It is reconsidered when the affected capability changes rather than through calendar expiry.
_Avoid_: Untracked drift, arbitrary customization, time-based waiver

**Interactive Shell**:
The user-facing command shell provided consistently across Targets. Zsh is the Interactive Shell; Bash remains a script and bootstrap dependency.
_Avoid_: `/bin/sh`, project entrypoint, login-script interpreter

**Interactive Shell Handoff**:
The guarded transition from an operating-system-owned interactive Bash session to Home Manager's Zsh on Linux Targets. It preserves the native account login shell for scripts and recovery, while macOS continues to enter its system Zsh directly.
_Avoid_: `chsh` to a Nix store path, non-interactive shell replacement, account login dependency on a Nix generation

**Native Support**:
A compatibility guarantee that a Target builds and runs on its declared CPU and operating-system architecture without cross-architecture emulation.
_Avoid_: Emulated support, cross-compilation guarantee

**Supported Baseline**:
An explicit operating-system family, version, and architecture combination covered by the compatibility promise. The initial baselines follow the personal Targets plus Ubuntu 24.04 and Debian 12 derived development images, rather than broad platform families.
_Avoid_: Any Linux image, moving latest platform, best-effort compatibility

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

**Credential Adapter**:
The Target-specific boundary that retains and supplies the Bootstrap Credential to the host broker: macOS Keychain, Windows Credential Manager through a fixed narrow helper for WSL, or a DGX systemd encrypted service credential bound to the host and TPM2. An unavailable or unqualified adapter makes the Target unsupported rather than permitting a weaker fallback.
_Avoid_: Dotfile, environment variable, general host-command bridge, same-user sandbox

**Bootstrap Credential**:
The non-retrievable Bitwarden access token for one Machine Identity. Its working copy lives behind the Target's Credential Adapter; its recovery copy lives in Bitwarden Password Manager. No plaintext fallback is permitted.
_Avoid_: Vault secret, shared machine token, dotfile, container input

**Credential Enrollment**:
The explicit Host Bootstrap operation that accepts a Bootstrap Credential once through a hidden prompt and stores it through the Target's validated credential adapter. Ordinary bootstrap only verifies the adapter; tokens never enter arguments, environment variables, files, logs, or shell history.
_Avoid_: Environment-file setup, command-line token, plaintext fallback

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
