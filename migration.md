# Migration Baseline

The exact Mac Migration Baseline is recorded locally before Stage 1
configuration changes and intentionally excluded from version control because
it contains host-specific generation metadata.

Stage 1 preserves `darwinConfigurations.mac`, the `~/.dotfiles` compatibility
link, `rebuild.sh`, and the existing managed editable destinations. The local
baseline remains the rollback reference until the first Environment Release is
Target Verified.
