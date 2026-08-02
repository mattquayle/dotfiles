# Final repository shape and migration prototype

> PROTOTYPE: this is a planning artifact, not an implementation skeleton. Throw it away after the repository shape and migration route are captured.

This prototype asks how the current working Mac-only repository should be divided so each accepted development-environment contract has one obvious home without turning a personal dotfiles repository into a framework.

## Current shape

The current flake exposes one `aarch64-darwin` configuration. `configuration.nix` owns macOS and Homebrew state, `home.nix` owns user packages and links, and `home/` contains the editable application configuration. `rebuild.sh` links the checkout to `~/.dotfiles` and switches the Mac generation.

## Proposed target tree

```text
.
├── flake.nix
├── flake.lock
├── CONTEXT.md
├── README.md
├── profiles/
│   ├── portable-core.nix
│   └── workstation.nix
├── targets/
│   ├── mac.nix
│   ├── dgx.nix
│   ├── wsl.nix
│   └── container.nix
├── modules/
│   ├── identity.nix
│   ├── shell/
│   ├── tools/
│   ├── editor/
│   ├── integrations/
│   ├── darwin/
│   └── linux/
├── home/
│   ├── AGENTS.md
│   ├── .codex/
│   └── .config/
├── bootstrap/
│   ├── macos.sh
│   ├── dgx.sh
│   └── windows.ps1
├── dotdev/
│   ├── broker/
│   ├── adapters/
│   └── schemas/
├── container/
│   ├── install/
│   ├── feature/
│   ├── carrier/
│   └── fixtures/
├── checks/
│   ├── evaluation/
│   ├── smoke/
│   ├── policy/
│   └── fixtures/
├── docs/
│   ├── architecture.md
│   ├── containers.md
│   ├── maintaining.md
│   └── migration.md
├── .github/
│   ├── dependabot.yml
│   └── workflows/
│       ├── ci.yml
│       └── release.yml
└── rebuild.sh
```

## Boundary rules

- `flake.nix` wires outputs and inputs; it does not contain Target behavior.
- The flake exposes only `darwinConfigurations.mac`, `homeConfigurations.wsl`, `homeConfigurations.dgx`, architecture-specific container profile packages, and Qualification Matrix checks.
- The flake exposes no reusable library API, generic host factory, arbitrary-user option surface, or framework extension mechanism. Projects consume published Feature or Carrier digests rather than importing internal modules.
- `targets/` contains the four composition roots and no reusable implementation.
- `profiles/` names the capability bundles assigned to Targets.
- `modules/` contains reusable declarative behavior, split only when ownership or platform behavior differs.
- Composition flows one way from flake output to Target, from Target to Profiles and Target-specific modules, and from Profiles to reusable modules. Profiles and reusable modules never import a Target.
- Mac composes Portable Core, Workstation, and macOS integration; DGX composes Portable Core, Workstation, and headless Linux integration; WSL composes Portable Core, Workstation, and WSL integration; containers compose Portable Core and container-user integration.
- Target differences stay in Target-specific modules or checked-in Compatibility Exceptions rather than scattered conditionals inside Portable Core.
- `home/` keeps the existing non-secret editable application configuration and stable out-of-store link destinations.
- `bootstrap/` contains the three native host entry points and nothing used inside Development Images.
- `dotdev/` contains the public schemas and host-side Secret Broker boundary; private entitlements and vault mappings never enter the repository.
- `dotdev/broker/` owns common broker behavior, `dotdev/adapters/` owns the three Target-specific credential boundaries, and `dotdev/schemas/` owns only public value-free request and capability schemas.
- Machine tokens, vault identifiers, Bootstrap Credentials, Secret Entitlements, Access Records, and Codex Sessions remain host-local and have no repository directory.
- A downstream `dev-environment.yaml` belongs to that project. This repository contains only its schema and public synthetic examples.
- `container/` contains both delivery adapters and their shared installer, not Project Toolchains or project-specific container definitions. Its fixtures cover one Feature-only consumer and one cross-launch Carrier consumer.
- `checks/` owns validation commands, fixtures, assertions, and policy inputs. Flake `checks` expose them per supported system; local Target Verification remains part of the apply path.
- `.github/workflows/ci.yml` selects hosted runners and invokes the flake checks. `.github/workflows/release.yml` adds final assembly and publication only after the same checks pass; workflow YAML does not duplicate test logic.
- `README.md` is the host install, bootstrap, apply, update, rollback, and troubleshooting guide.
- `CONTEXT.md` remains a glossary only.
- `docs/architecture.md` explains Target, Profile, module, container, and secret boundaries.
- `docs/containers.md` explains Feature and Carrier consumption, launchers, and runtime Secret Requests.
- `docs/maintaining.md` explains updates, Compatibility Exceptions, qualification, releases, and withdrawal.
- `docs/migration.md` holds this staged route during implementation and is removed after the first Environment Release is Target Verified.
- Native bootstrap usage stays beside each script. Detailed decision history stays in Linear rather than being duplicated as ADRs.
- `rebuild.sh` remains permanently as a logic-free Mac convenience wrapper around the canonical macOS apply path.

## Current-to-final mapping

| Current location | Final ownership |
| --- | --- |
| `flake.nix` inputs and Mac output | Root `flake.nix`, reduced to input and output wiring |
| `configuration.nix` Mac defaults and user declaration | `targets/mac.nix` plus `modules/darwin/` |
| `configuration.nix` Homebrew declarations | `modules/darwin/homebrew.nix` |
| `home.nix` universal packages and shell behavior | `profiles/portable-core.nix` plus `modules/shell/` and `modules/tools/` |
| `home.nix` long-lived-host behavior | `profiles/workstation.nix` plus `modules/integrations/` |
| `home.nix` personal Git identity | `modules/identity.nix` |
| `home.nix` Target-specific links and font behavior | The relevant Target-specific module or Compatibility Exception |
| `home/` application configuration | Remains under `home/`; linked on long-lived Targets and embedded immutably in Development Images |
| `rebuild.sh` | Permanent Mac wrapper delegating to the canonical macOS apply path |

Stage 1 removes the old root `configuration.nix` and `home.nix` after their declarations have moved and the Mac output comparison passes. They do not remain as parallel compatibility implementations.

## Accepted migration route

### Stage 1: Preserve and reshape Mac

- Record the Migration Baseline.
- Move the current declarations into the Target, Profile, and module boundaries without changing behavior.
- Preserve `darwinConfigurations.mac`, `~/.dotfiles`, existing managed destinations, and `rebuild.sh`.
- Add the secretless hosted Mac build.
- Roll back with the Migration Baseline checkout and Nix generation.

### Stage 2: Extract portability and add Linux Targets

- Complete the Portable Core and Workstation boundaries.
- Add WSL and DGX outputs plus their native Host Bootstraps.
- Bring each Target up secretlessly, adopting WSL before DGX.
- Keep every Target independent so one failed adoption cannot change another.

### Stage 3: Add development-container consumption

- Add the shared installer, Dev Container Feature, Installer Carrier, and public fixture project.
- Prove the Dev Container, Docker Compose, and direct Docker paths without credentials.
- Add the `dotdev` host broker and approved runtime credential, capability, and Browser Handoff paths only after secretless launch works.
- Keep Project Toolchains and project container definitions outside this repository.

### Stage 4: Add release delivery

- Complete the hosted Qualification Matrix and public security gates.
- Add GHCR publication, Dependabot proposals, Release Manifest generation, and local apply and rollback behavior.
- Publish the first Environment Release only after the preceding stages are independently usable.
- Retain each prior stage as a Git and Nix rollback point until the first release is Target Verified.

## Stage exit conditions

- Stage 1 exits when the reorganized Mac builds, activates, preserves the existing tool and configuration inventory, and can return to the Migration Baseline.
- Stage 2 exits when Mac, WSL, and DGX each build; both Linux Host Bootstraps succeed twice without unintended changes; and Portable Core versions agree across all three Targets.
- Stage 3 exits when one release identity launches secretlessly through Dev Containers, Docker Compose, and direct Docker on both architectures, then approved Brokered Sessions expose only requested credentials and capabilities.
- Stage 4 exits when the hosted Qualification Matrix passes, both public artifacts can be pulled anonymously by digest, the Release Manifest matches them, and one Target can locally apply and roll back the first Environment Release.
- A failed exit condition stops the current stage without changing the last accepted stage on another Target.

## Git handoff

- Implement each stage on its own branch and land it through one reviewed pull request.
- Keep commits within a stage small enough to review, while requiring the stage exit condition before merge.
- Keep `main` usable after every merged stage and do not carry all four stages on one long-lived branch.
- Fix or abandon a failed stage on its branch. Do not disturb an already accepted stage on `main`.
- Keep the Migration Baseline tag until the first Environment Release is Target Verified, after which normal release pins become the recovery references.

## Explicit migration scope

- Preserve the Host Applications already declared by the Mac Migration Baseline.
- Add only the agreed Windows Host Baseline: WSL2, PowerShell 7, WezTerm, Docker Desktop, and Hack Nerd Font.
- Do not add other convenience or host-only applications during this migration. Consider them later only in response to a concrete personal need.
