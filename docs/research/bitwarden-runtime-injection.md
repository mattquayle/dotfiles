# Bitwarden runtime secret injection

_Research current as of 2026-08-02._

## Decision

Use Bitwarden Secrets Manager as the source of truth for static development
credentials, but make each long-lived host—not each container—the Bitwarden
client and trust boundary.

Create one read-only machine account and one expiring access token for each of
the Mac, DGX Spark, and WSL2 environments. A host-side launcher should retrieve
only the logical secrets requested by a reviewed project manifest, materialize
them at runtime, start the development container, and clean up. Containers must
not receive `BWS_ACCESS_TOKEN` and must not run `bws` themselves. This design:

- uses all three machine accounts included in the current Free plan, rather
  than consuming accounts for ephemeral containers;
- makes revocation granular by host;
- prevents a compromised container from reading every secret assigned to its
  host's machine account; and
- keeps the public repository limited to secret names, schemas, and launcher
  logic.

Bitwarden models secrets as key-value pairs, groups them into projects, and
grants a machine account read-only or read-write access to selected projects.
Access tokens inherit the machine account's scope
([overview](https://bitwarden.com/help/secrets-manager-overview/),
[machine accounts](https://bitwarden.com/help/machine-accounts/)). The Free
plan currently allows three projects and three machine accounts, but does not
include event/audit logs
([plan comparison](https://bitwarden.com/help/secrets-manager-plans/)). This
means Bitwarden projects cannot initially map one-to-one to every source-code
project. Use the three as broad trust domains, for example `developer-core`,
`package-registries`, and a reserved domain, while the launcher performs the
finer per-container allowlisting.

## Bootstrap and interactive hosts

`bws` is cross-platform on Windows, macOS, and Linux. It authenticates with an
access token issued to a machine account, supplied as `BWS_ACCESS_TOKEN` or an
inline CLI option
([Secrets Manager CLI](https://bitwarden.com/help/secrets-manager-cli/)). An
access token is shown only once: Bitwarden does not retain a retrievable copy.
It can have an expiry and can be revoked at any time
([access tokens](https://bitwarden.com/help/access-tokens/)). Consequently the
access token is a bootstrap secret and cannot usefully be stored only inside
the Secrets Manager vault that it unlocks.

For each host:

1. Create a named, read-only machine account and assign only the required
   Bitwarden projects.
2. Generate a separately named, expiring token. Ninety days is a reasonable
   initial operational policy, not a Bitwarden requirement.
3. Save the recovery copy in the existing Bitwarden Password Manager account,
   then install the working copy into the host's native secure credential
   store through an interactive bootstrap step. Do not export it from shell
   startup files. On a headless Linux host without a usable keyring, use a
   root/user-readable-only encrypted credential facility and document that as
   a platform exception; do not fall back silently to a dotfile.
4. Have the launcher read the token into its own process environment only for
   the lifetime of `bws`, then unset it. Never pass it through Docker.

The `bws` state directory contains encrypted authentication state and can
reduce repeated-authentication rate limiting; the default is
`~/.config/bws/state` and state can be disabled
([CLI state](https://bitwarden.com/help/secrets-manager-cli/#config---state)).
Treat that directory as host-local state: do not mount it into containers or
manage it through Home Manager.

## Public development-container contract

A public repository may declare a manifest of logical requirements, such as:

```yaml
secrets:
  - name: github.development_token
    target: env:GH_TOKEN
  - name: npm.read_token
    target: env:NPM_TOKEN
  - name: vendor.client_pem
    target: file:/run/user-secrets/vendor/client.pem
```

The manifest contains no values or Bitwarden access token. Secret UUIDs and
project IDs are not authorization credentials, but logical names are preferable
because they disclose less metadata and avoid coupling public projects to one
vault. The host keeps the logical-name mapping and authorization policy outside
Git.

This is not a security boundary against malicious repository code. Docker
explicitly treats Compose files as trusted input: they can read host files and
request privileged mounts, and even file-backed secrets may appear in
`docker compose config` output
([Compose trust model](https://docs.docker.com/compose/trust-model/)). The
launcher must therefore show the requested secret names and require approval
on first use and whenever that manifest changes. Inject secrets only after the
container definition and startup hooks have been reviewed.

Support the three launch styles with one broker and thin adapters:

- **Direct Docker:** the broker prepares runtime inputs, invokes `docker run`,
  and removes temporary inputs when the container exits.
- **Docker Compose:** the adapter generates a private override outside the
  checkout. Compose can grant secrets per service and mounts them read-only at
  `/run/secrets/<name>`
  ([Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)).
- **Dev Containers:** use the same Compose override or explicit read-only
  mounts; do not put values in `devcontainer.json`, `containerEnv`, or lifecycle
  commands. Editor-specific credential forwarding remains an adapter, not the
  canonical mechanism.

## Environment-shaped and file-shaped values

Prefer files. The broker should create a private temporary directory on a
memory-backed filesystem where the host supports one, set `umask 077`, write
values without printing them, mount individual files read-only, and remove the
directory on normal exit and signals. Compose's local file-backed secrets are
bind mounts; `uid`, `gid`, and `mode` remapping is not implemented for this
case, so the broker must create host files with suitable ownership and mode
([Compose service reference](https://docs.docker.com/reference/compose-file/services/#secrets)).
Bitwarden values are strings, so a file-shaped secret is the complete textual
file; binary material should be base64-encoded in the vault and decoded by the
broker directly into the private file.

Use environment variables only when the consumer requires them. Docker warns
that environment variables are broadly accessible and can be printed by debug
logs
([Compose secrets guidance](https://docs.docker.com/compose/how-tos/use-secrets/)).
Do not use `bws run` across the whole Bitwarden project merely for convenience:
although it can inject a selected project and start with a reduced inherited
environment, it exposes all selected values as child-process environment
variables and `--no-inherit-env` is explicitly not a sandbox
([`bws run`](https://bitwarden.com/help/secrets-manager-cli/#run)). Retrieve the
allowlisted secret identifiers individually and never print the returned JSON.

## Credential-specific treatment

### Codex

For long-lived hosts, use interactive `codex login` and configure
`cli_auth_credentials_store = "keyring"`. Codex supports browser login, device
code login on headless machines, and API-key login via stdin; it otherwise may
cache access tokens in plaintext at `~/.codex/auth.json`
([Codex authentication](https://developers.openai.com/codex/auth)).

For development containers, do not copy a host's general `auth.json` into an
image. Prefer a per-container or per-project persistent credential volume and
perform device-code login interactively. This keeps refreshable ChatGPT session
state out of Bitwarden and allows Codex to update its cache. If non-interactive
API-key authentication is deliberately chosen, keep `OPENAI_API_KEY` in
Secrets Manager, pipe it to `codex login --with-api-key`, immediately unset it,
and persist only the resulting container credential volume. The OpenAI docs
recommend API-key authentication for programmatic workflows and warn that
`auth.json` contains access tokens and must not be committed or shared
([Codex authentication](https://developers.openai.com/codex/auth#credential-storage)).

### GitHub and Git

Keep SSH private keys on the host and forward only the SSH-agent socket. The
Dev Containers extension already supports forwarding a running host agent and
reusing the host's Git credential helper
([VS Code credential sharing](https://code.visualstudio.com/remote/advancedcontainers/sharing-git-credentials)).
Agent forwarding lets a container request signatures, so enable it only for a
trusted container, never copy the key files, and do not forward an agent with
unrelated high-value identities loaded.

For GitHub CLI operations that cannot use the Git credential path, store a
separate fine-grained development token in Secrets Manager and expose it as
`GH_TOKEN` only to containers that request it. `GH_TOKEN` takes precedence over
stored GitHub CLI credentials and is the documented headless mechanism
([GitHub CLI environment](https://cli.github.com/manual/gh_help_environment)).
Do not mount the whole host GitHub CLI config: `gh auth login` may fall back to
a plaintext file when no secure credential store exists
([GitHub CLI authentication](https://cli.github.com/manual/gh_auth_login)).

### Package and image registries

Keep a public, project-scoped `.npmrc` template containing
`//registry.npmjs.org/:_authToken=${NPM_TOKEN}` and inject a granular,
least-privilege `NPM_TOKEN` only for projects that require private packages or
publishing. npm explicitly documents this checked-in placeholder pattern and
warns not to commit token values
([npm private-package guidance](https://docs.npmjs.com/using-private-packages-in-a-ci-cd-workflow/)).
Registry credentials must be scoped to the registry URI
([`.npmrc` reference](https://docs.npmjs.com/cli/v12/configuring-npm/npmrc/#auth-related-configuration)).

Docker registry authentication normally belongs to the host Docker CLI and its
credential helper. Inject a registry token or a narrowly mounted temporary
Docker config only when Docker itself runs inside the development container.
Never mount the entire host Docker config. Any authentication needed during an
image build must use BuildKit secret mounts, not Dockerfile `ARG` or `ENV`,
because the latter persist in image metadata or layers
([Docker build check](https://docs.docker.com/reference/build-checks/secrets-used-in-arg-or-env/),
[build secrets](https://docs.docker.com/build/building/secrets/)).

## Rotation, revocation, recovery, and audit

- Issue one token per host, name it with host and creation date, set an expiry,
  and record owner and next-rotation date as non-secret metadata.
- Rotate by creating the replacement, installing and testing it on that host,
  then revoking the old token. Revocation immediately prevents retrieval and
  decryption by machines using that token
  ([access-token revocation](https://bitwarden.com/help/access-tokens/#revoke-an-access-token)).
- If a host or container is suspected compromised, revoke its Bitwarden access
  token first, then rotate every downstream credential that the host or
  container could read. Revoking the Bitwarden token cannot invalidate values
  already retrieved.
- Retain the bootstrap-token recovery copy in Password Manager and maintain an
  offline backup of Secrets Manager data, encrypting and access-restricting the
  exported JSON immediately. Secrets Manager exports include projects and
  secrets but exclude machine accounts and access tokens, and require an
  organization owner or admin
  ([Secrets Manager export](https://bitwarden.com/help/export-secrets-data/)).
- The Free plan has no event/audit logs. Treat this as an explicit accepted gap,
  use provider-side logs where available, and revisit a paid plan if attribution
  or incident investigation becomes important. Paid Bitwarden machine-account
  logs record secret access and can be exported
  ([machine-account events](https://bitwarden.com/help/machine-accounts/#machine-account-events),
  [plan comparison](https://bitwarden.com/help/secrets-manager-plans/)).

## Non-negotiable leakage controls

- No secret value or `BWS_ACCESS_TOKEN` in Git, flake inputs, Nix expressions,
  Home Manager-generated files, derivation arguments, or build logs. The Nix
  store is readable by all local users and may be copied to binary caches; Nix
  recommends reading secrets from access-controlled files at runtime
  ([Nix secrets manual](https://releases.nixos.org/nix/nix-2.33.1/manual/store/secrets.html)).
- No secret in Dockerfile `ARG`/`ENV`, image layers, build context, Compose or
  Dev Container JSON, checked-in `.env`, shell startup files, command-line
  arguments, or shell history.
- Launcher output contains names and status only. Disable shell tracing around
  retrieval, never log `bws` JSON, redact child-process failures, and avoid
  commands such as `env`, `set`, `docker inspect`, or debug HTTP tracing in a
  secret-bearing session.
- Mount only individual required files or sockets. Never mount the Bitwarden
  token, Bitwarden state, the whole home directory, `.ssh`, `.codex`, or a
  catch-all credential directory.
- Ensure cleanup on signals, but assume a hard crash can leave host temporary
  files behind. Sweep broker-owned stale directories on next launch and keep
  their parent inaccessible to other users.

## Implementation questions that remain

The architecture decision does not require choosing implementation details
yet. A small cross-platform spike should establish: the native credential-store
adapter for macOS, WSL2, and DGX; whether WSL should use its Linux keyring or a
Windows credential bridge; a safe transport from the broker into each launcher;
and how manifest approval is bound to a reviewed content digest. Those choices
must preserve the host-broker boundary and the leakage controls above.
