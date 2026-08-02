# Credential Adapter Research

Status: planning recommendation for the Host Bootstrap and Secret Broker. This report does not implement an adapter or change a host.

## Question

How should a public dotfiles repository enroll and retain each Target's Bitwarden Secrets Manager access token without a plaintext fallback, while still supporting WSL, a headless DGX Spark, browser-assisted enrollment, and redacted verification?

## Recommendation

Use one platform-owned encrypted store per long-lived Target and keep the Bitwarden access token inside a host-side broker boundary:

| Target | Required adapter | Exact recommendation |
| --- | --- | --- |
| `mac` | macOS Keychain | Store one non-synchronizing generic-password item with service `io.github.mattquayle.dotfiles.bitwarden-secrets-manager` and account `machine-token:mac`. A native broker reads it through Keychain Services and authenticates through the Bitwarden Secrets Manager SDK. |
| `wsl` | Windows Credential Manager | Store one `CRED_TYPE_GENERIC`, `CRED_PERSIST_LOCAL_MACHINE` credential with target name `mattquayle/dotfiles/bitwarden-secrets-manager/wsl`. A pinned native Windows helper calls `CredWriteW`, `CredReadW`, and `CredDeleteW` directly. WSL may invoke only this fixed helper interface, never a generated PowerShell or `cmd.exe` command. |
| `dgx` | systemd encrypted service credential | Store one system-scoped `dotfiles-bitwarden-secrets-manager-dgx` credential encrypted with `host+tpm2`. A system service runs the broker as the Host Account and receives the token through `LoadCredentialEncrypted=`. Use a system-scoped credential for the initial implementation because DGX OS 7 is based on Ubuntu 24.04 and user-scoped encryption requires systemd 256 or newer. |
| `container` | None | Never install a Bootstrap Credential in a Development Container. The host broker retrieves approved values and materializes only the requested application secrets. |

All adapters must fail closed when their required store or security property is unavailable. They must not fall back to a dotfile, repository file, shell profile, command argument, global environment variable, container mount, or diagnostic output.

Apple documents Keychain Services as encrypted storage for small user secrets and provides generic-password items for data without Internet-password attributes ([Keychain Services](https://developer.apple.com/documentation/security/keychain-services/), [Adding a password to the keychain](https://developer.apple.com/documentation/security/adding-a-password-to-the-keychain)). Microsoft recommends Credential Manager and states that it encrypts credentials with the user's logon-session key ([Handling Passwords](https://learn.microsoft.com/en-us/windows/win32/secbp/handling-passwords)). systemd credentials provide authenticated encryption at rest and constrained delivery to a service at activation time ([System and Service Credentials](https://systemd.io/CREDENTIALS/)).

## Bitwarden enrollment facts

A Bitwarden Secrets Manager access token belongs to a machine account and grants only that account's assigned secret access. Bitwarden displays a newly generated token once, does not retain a retrievable copy, and cannot show it again later ([Access Tokens](https://bitwarden.com/help/access-tokens/)). Consequently:

1. Enrollment opens the Bitwarden Secrets Manager web application so the Human Administrator can create or rotate the Target's token.
2. The Human Administrator copies the one-time value into an enrollment-only hidden terminal prompt.
3. The enrollment process writes it directly to the Target's selected adapter.
4. The broker validates it by authenticating through the Bitwarden Secrets Manager SDK.
5. Ordinary bootstrap only verifies the adapter and broker. It never asks for or replaces a token.

Bitwarden does not document an OAuth device grant, browser callback, or API that generates a Secrets Manager machine access token. The browser step therefore cannot complete token transfer automatically. The supported interaction is browser creation followed by a one-time hidden prompt. Bash `read -s` disables terminal echo ([Bash Reference Manual](https://www.gnu.org/software/bash/manual/bash.html)); Windows PowerShell offers `Read-Host -AsSecureString` for masked input ([Read-Host](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/read-host)). An implementation should prefer a small native enrollment program where doing so permits deterministic buffer clearing.

The Bitwarden SDK can authenticate with an access token and retrieve individual secrets ([Secrets Manager SDK](https://bitwarden.com/help/secrets-manager-sdk/)). The broker should integrate the SDK directly. Bitwarden also supports `BWS_ACCESS_TOKEN` and `--access-token` for its CLI ([Secrets Manager CLI](https://bitwarden.com/help/secrets-manager-cli/)), but those mechanisms do not satisfy this repository's stronger broker-only token contract. A global environment variable spreads to descendants, and a command option exposes the token in process arguments.

## macOS Keychain adapter

Use a generic-password item with fixed, namespaced `service` and `account` attributes. Do not mark it synchronizable. Restrict access to the broker executable where the final implementation and code-signing model allow it. Keychain item classes tell the system which data is secret and must be encrypted; Apple documents add, query, update, and delete operations for this lifecycle ([Item class keys and values](https://developer.apple.com/documentation/security/item-class-keys-and-values), [Using the keychain to manage user secrets](https://developer.apple.com/documentation/security/using-the-keychain-to-manage-user-secrets)).

Keychain is an at-rest and user-session control, not protection from a fully compromised Host Account. The implementation must test locked-keychain and denied-access outcomes without replacing them with a plaintext prompt during ordinary retrieval.

## WSL and Windows Credential Manager adapter

### Supported contract

The Windows helper should expose a versioned, structured interface with a closed set of operations:

- enroll the one Target token from standard input;
- verify adapter and token health without returning the token;
- authenticate the broker and retrieve an approved Bitwarden secret;
- remove the Target token;
- run the disposable adapter canary; and
- open an allowlisted HTTPS enrollment URL.

It must not accept a shell command, executable path, arbitrary Windows verb, arbitrary file, or unvalidated URI. It should call the Win32 APIs directly and zero secret buffers after use. Microsoft explicitly recommends `SecureZeroMemory` because ordinary memory clearing can be optimized away ([Handling Passwords](https://learn.microsoft.com/en-us/windows/win32/secbp/handling-passwords), [SecureZeroMemory](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa366877%28v%3Dvs.85%29)).

`CredReadW` reads from the credential set associated with the current token's logon session. It returns distinct missing-credential and missing-logon-session errors ([CredReadW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credreadw)). `CredWriteW` creates or replaces the named item, and `CredDeleteW` removes it ([CredWriteW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credwritew), [CredDeleteW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-creddeletew)). A generic credential leaves the blob format to this application. `CRED_PERSIST_LOCAL_MACHINE` persists across later logon sessions of the same Windows user on the same computer without roaming it to another computer ([CREDENTIALW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/ns-wincred-credentialw)).

WSL officially supports launching a Windows executable directly from Linux ([WSL interoperability](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)). This supports a fixed helper without constructing a PowerShell command line. The helper artifact must be installed outside the repository's writable checkout, pinned or signed, and checked for expected version and identity before every sensitive operation.

### Boundary that cannot be claimed

The helper narrows this repository's interface and prevents command injection through that interface. It does not turn Windows Credential Manager into an application-isolation boundary. Code running as the same Windows user can call the same credential APIs. Standard WSL interoperability also allows the user to run other Windows executables. Therefore:

- do not claim that the adapter protects a token after arbitrary same-Windows-user code execution;
- do not claim that the helper globally prevents Windows command execution from WSL; and
- treat compromise of either the Windows Host Account or its WSL Target as compromise of that Machine Identity.

If the intended requirement is to disable WSL interoperability globally, direct invocation of a Windows helper and automatic Windows browser launch are incompatible with that requirement. A separately running Windows broker with a constrained, authenticated cross-VM transport would require a prototype before it could replace this design.

## DGX Spark adapter

### Why GNOME Keyring is not the required adapter

DGX Spark is a DGX OS 7, Ubuntu 24.04, ARM64 Target ([DGX OS 7 User Guide](https://docs.nvidia.com/dgx/dgx-os-7-user-guide/)). It can have a desktop, but this environment defines it as headless by default and expects SSH access.

Bitwarden's own Linux keyring guidance says its GNOME Keyring and libsecret method does not work in a headless environment ([Securely store Secrets Manager access tokens](https://bitwarden.com/blog/how-to-securely-store-your-secrets-manager-access-tokens-with-bash-scripting/)). The Secret Service specification also permits a collection to be locked and an unlock operation to return an interactive prompt ([Secret Service locking and unlocking](https://specifications.freedesktop.org/secret-service/latest/unlocking.html)). GNOME Keyring is therefore an optional desktop convenience, not the acceptance-path store for DGX.

### systemd credential contract

Use `systemd-creds encrypt --with-key=host+tpm2` during the bounded privileged enrollment phase. Store only the authenticated ciphertext on disk. Configure a system service with `User=` set to the Host Account and `LoadCredentialEncrypted=` set to the exact credential. The broker reads the read-only file named by `$CREDENTIALS_DIRECTORY` and passes the token to the Bitwarden SDK in its own process.

systemd documents these properties:

- encryption uses AES-256-GCM, which provides confidentiality and integrity;
- the key can combine a TPM2-derived key with `/var/lib/systemd/credential.secret`;
- the combined default, when available, binds decryption to both the hardware and OS installation;
- plaintext is produced only when the consuming service starts;
- the credential is read-only, restricted to the unit's user and root, and placed in non-swappable memory where possible; and
- the encrypted credential name is authenticated, preventing silent reuse under another name.

These properties are documented in [System and Service Credentials](https://systemd.io/CREDENTIALS/), [`systemd-creds(1)`](https://www.freedesktop.org/software/systemd/man/latest/systemd-creds.html), and [`systemd.exec(5)`](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html).

Do not use `--with-key=null` or `auto-initrd`. systemd documents that null-key mode has no confidentiality or authenticity, and `auto-initrd` may select it when no TPM is present. Although `--with-key=auto` fails when neither a TPM nor a persistent host key is usable, it can legitimately select only the host key. The exact DGX recommendation is therefore `host+tpm2`, with no weaker fallback.

NVIDIA documents a discrete TPM on DGX Spark, but its porting guide says TPM enablement can differ by model or configuration; current release notes report a TPM firmware component ([DGX Spark software stack](https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/software-requirements.html), [DGX Spark release notes](https://docs.nvidia.com/dgx/dgx-spark/release-notes.html)). Bootstrap must validate a usable TPM device on the actual Target. Firmware presence is not proof that the OS can use it.

User-scoped `systemd-creds encrypt --user` was added in systemd 256. The initial implementation must not assume it exists on an Ubuntu 24.04 base. A system-scoped credential consumed by a system service running as the Host Account works with the earlier systemd credential model. A later migration to a user service is permissible only after the installed systemd version and headless user-manager lifecycle are verified.

The system service avoids a dependency on a graphical login, a desktop D-Bus session, or an unlocked desktop keyring. It does not protect against root, a compromised broker process, or arbitrary code already able to inspect or control the broker's Host Account.

## Browser handoff

### Mac and WSL

On Mac, the approved browser capability can ask the operating system to open the allowlisted HTTPS Bitwarden origin. On WSL, the fixed Windows helper can ask Windows to open that origin in the user's default browser. Windows documents that the `http:` and `https:` URI schemes launch the default browser ([Launch the default Windows app for a URI](https://learn.microsoft.com/en-us/windows/apps/develop/launch/launch-default-app)).

The helper must validate the complete URI before invoking the Windows URI launcher. `ShellExecuteW` is intentionally broad and can invoke registered verbs, applications, or files, so its general interface must not be exposed to repository input ([ShellExecuteW](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/nf-shellapi-shellexecutew)).

### DGX over SSH

A remote program in a plain SSH session cannot portably force the SSH client's computer to launch a browser. NVIDIA's documented remote DGX Dashboard flow establishes an SSH tunnel and then has the user open the client browser; NVIDIA Sync supplies a local companion that opens it automatically ([DGX Dashboard](https://docs.nvidia.com/dgx/dgx-spark/dgx-dashboard.html)).

Exact automatic handoff for DGX therefore requires a local trusted companion, such as `dotfiles connect dgx`, on the Mac or Windows client. That companion should:

1. establish the SSH connection and any required loopback forwarding;
2. accept only a versioned browser-handoff message from the trusted remote bootstrap;
3. validate an allowlisted HTTPS origin and an enrollment nonce;
4. open the local default browser; and
5. display the same URL for manual recovery.

Plain `ssh` remains supported for development, but its enrollment behavior is a clickable URL plus explicit instructions. It does not meet the automatic-browser acceptance criterion. Calling `xdg-open` remotely is not an acceptable substitute because it targets the DGX session, not the SSH client's browser.

OAuth 2.0 Device Authorization Grant is designed for browserless clients ([RFC 8628](https://www.rfc-editor.org/info/rfc8628/)), but Bitwarden does not document that grant for Secrets Manager access-token creation. It is not available as a basis for this contract.

## Trust and threat boundaries

This plan protects against accidental disclosure, public-repository exposure, plaintext persistence, offline theft within the documented adapter properties, and unintended propagation into containers. It does not promise protection after compromise of the trusted host identity.

| Boundary | What is protected | What is not protected |
| --- | --- | --- |
| Public repository | Contains adapter code, logical names, and tests only. No token, private mapping, recovery copy, or ciphertext tied to a Target is committed. | A malicious checkout must still be denied by Source Trust and Secret Entitlement policy. |
| OS user | Keychain and Credential Manager separate another OS user's ordinary session. systemd restricts the runtime credential file to the service user and root. | Arbitrary code executing as the broker's user, Windows user, or root is inside the trust boundary. |
| Broker | The machine token remains at rest in the OS adapter and is loaded only into the broker/SDK process for use. Containers receive requested secret values, never the machine token. | Requested application secrets necessarily exist in their intended consumer or materialization for the session. |
| Machine account | Bitwarden limits the token to the Machine Identity's assigned projects and permissions. | Target compromise exposes everything that Machine Identity can retrieve until the token is revoked. |
| Browser handoff | Only a trusted local component may open a small allowlist of HTTPS origins. | A remote repository or arbitrary URI must not gain a general host-launch capability. |

The native helper, broker executable, and service definitions are trusted computing base. They need pinned provenance, version checks, restrictive file ownership, no repository-writable load path, and redacted structured logging. A public image or public repository is acceptable only because credentials and host-local entitlements remain outside it.

## Acceptance tests

Every Target adapter must pass the following tests before bootstrap reports support. Tests use a disposable random canary or a dedicated non-sensitive Bitwarden test secret. They print status and metadata only.

| Test | Required procedure and result |
| --- | --- |
| Enroll | Open the allowlisted Bitwarden web page through the approved Browser Handoff. Read the new token once with terminal echo disabled. Write directly to the adapter without argv, a global environment variable, a temporary plaintext file, shell history, or logs. Authenticate through the broker/SDK and report only success or a typed error. |
| Adapter canary | Generate random bytes in broker memory. Store under a unique test identifier, retrieve, compare in constant time, remove, and verify a second retrieval returns the documented not-found state. Never print the bytes. On DGX, encrypt an exact-name credential and have a disposable service compare it in memory rather than running `systemd-creds cat`. |
| Restart | Stop the broker, terminate the WSL or SSH session, start a fresh session, and restart the broker. It must authenticate without re-enrollment. A Target-level qualification run must also cover one host reboot because the chosen stores are intended to persist across logon or service sessions. |
| Retrieve | Ask for one dedicated test secret through the normal host broker path and inject it only into an explicitly launched test process. The process proves equality in memory and exits. The machine token never crosses into WSL shell state, a container, or the test process. |
| Redact | Search captured stdout, stderr, bootstrap logs, broker logs, process arguments, inherited environment, generated reports, container inspection output, and repository changes for both the token canary and retrieved-secret canary. Neither value may appear. Logs contain only Target, adapter, operation, logical alias where allowed, outcome, and typed error. |
| Remove | Delete the exact adapter item, clear broker memory, restart the broker, and verify ordinary retrieval fails with `credential-missing`. A second removal is idempotent and returns already absent without recreating anything. |
| Tamper | Alter the DGX encrypted credential and verify authenticated decryption fails. Present an unexpected helper version or identity on WSL and verify it is rejected before credential access. |
| Revoke | Revoke a dedicated Bitwarden test token and verify the broker reports authentication denied without prompting, using cached values, or falling back to another Machine Identity. |
| Browser fallback | Disable or remove the local browser companion. Mac/WSL must return a typed launch failure plus the validated URL. Plain DGX SSH must display the clickable URL and state that automatic opening is unavailable. No general URI or command execution is attempted. |
| Fail closed | Exercise each unsupported state listed below. No test may produce a plaintext fallback, activate a partially configured broker, or mark bootstrap successful. |

Windows canary implementation should use a unique generic-credential target, `CredWriteW`, `CredReadW`, in-memory comparison, `CredDeleteW`, then require `ERROR_NOT_FOUND`. It must clear every blob buffer with `SecureZeroMemory`. DGX canary implementation should use `host+tpm2`, exact credential-name binding, a disposable systemd unit, and a broker-side comparison result. The encrypted test artifact and unit are removed after verification.

## Required fail-closed states

Bootstrap must stop with non-secret recovery guidance for any of these states:

- the selected adapter is absent, locked, denied, corrupt, or cannot persist a canary;
- the token item is missing or the Bitwarden token is invalid, expired, or revoked;
- the Windows helper is absent, unexpected, repository-writable, unsigned when signing is required, or has an incompatible protocol version;
- WSL interoperability is disabled under the direct-helper design;
- the Windows process has no credential set for its logon session, including the documented network-logon case;
- the Credential Manager token exceeds the generic credential blob limit;
- DGX lacks `systemd-creds`, `LoadCredentialEncrypted=`, a persistent credential host key, or the system-service capability selected by this design;
- DGX has no usable TPM2 device or cannot create and later decrypt a `host+tpm2` credential;
- the DGX ciphertext fails authentication, has the wrong embedded name, or was created for another machine;
- a per-user DGX design is selected but installed systemd is older than 256 or the headless user manager cannot be proven available;
- a required automatic DGX Browser Handoff is attempted from plain SSH without the local companion;
- the URI is not HTTPS, its origin is not allowlisted, or the handoff request comes from untrusted source; or
- a canary, restart, retrieval, removal, redaction, tamper, or revocation test fails.

Containers, CI jobs, non-interactive bootstrap, and untrusted checkouts are unsupported enrollment contexts. They remain secretless and receive instructions to enroll from an approved long-lived Target.

## Remaining uncertainties and prototype requirements

These points cannot be resolved from documentation alone and must remain acceptance gates for implementation work:

1. **DGX TPM state:** NVIDIA documents the hardware and firmware, but the actual Founders Edition or partner device may expose a different enablement state. Record `systemd-creds` version, TPM device discovery, Secure Boot state, and a real `host+tpm2` round trip on the target.
2. **DGX systemd version:** Confirm the installed version and whether NVIDIA backports any user-credential behavior. Keep the system-service design unless a user-service prototype passes reboot and SSH-only testing.
3. **Windows helper provenance:** Choose the signing, installation, and update mechanism, then prove WSL cannot substitute a repository-controlled binary at the trusted path.
4. **Cross-boundary threat model:** Decide whether normal WSL interoperability is acceptable. If the policy requires global prevention of Windows executable launch, prototype a dedicated Windows broker transport instead of the direct helper.
5. **Same-user isolation:** Neither Credential Manager nor a systemd service is a defense against arbitrary code already running as the trusted broker user. Confirm that Source Trust, Secret Entitlements, least-privilege machine accounts, and rotation are the intended controls.
6. **DGX browser companion:** Select and prototype the local message and tunnel mechanism on both Mac and Windows. Plain SSH cannot satisfy automatic opening.
7. **Memory handling:** Verify the selected Bitwarden SDK binding permits bounded token lifetime and deterministic clearing where practical. Managed-language strings may leave copies that cannot be reliably zeroed.
8. **Recovery copy:** Bitwarden cannot retrieve a generated access token. Confirm the separately approved recovery-copy workflow and rotation procedure without introducing a second plaintext store.

Until these gates pass, the report supports the interface and security contract but not a claim that either WSL or DGX credential enrollment is production-ready.
