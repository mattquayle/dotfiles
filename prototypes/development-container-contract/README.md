# Development-container consumption contract prototype

> PROTOTYPE: throw this directory away after the contract decision is captured.

This prototype asks: which repository-facing contract lets one project-owned
Ubuntu or CUDA toolchain consume the pinned Portable Core through Dev
Containers, Docker Compose, and direct Docker without maintaining duplicate
environment definitions?

## Verdict

Use the `unified` contract for cross-launch projects: one `Dockerfile.dev`, a
Compose `workspace` service shared with Dev Containers, and direct Docker as a
single-container path. Keep `dev-environment.yaml` limited to Secret and
Capability Requests, and require `dotdev` for credential-bearing sessions.
Dev-Container-only projects use the Feature instead of the Installer Carrier;
no project declares both consumption modes.

It compares three shapes and renders the exact files, commands, ownership
boundaries, and duplication each would expose to a project author. It does not
build images or retrieve credentials.

Run it with:

```bash
./prototypes/development-container-contract/prototype.sh
```

The initial view is the recommended `unified` contract. Use the displayed keys
to switch contract, project, and launch path. For a non-interactive snapshot:

```bash
./prototypes/development-container-contract/prototype.sh --snapshot unified cuda compose
```
