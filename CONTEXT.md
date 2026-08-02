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

**Container User**:
The project-selected non-root account that receives the Portable Core inside a Development Container. Its name and numeric identity may vary with the project image and bind-mount requirements.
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
