# Guarded: a machine without Rust (e.g. this Fedora desktop) has no ~/.cargo, and an
# unguarded source errors on EVERY shell start. Same pattern as concord.env.fish.
test -f "$HOME/.cargo/env.fish" && source "$HOME/.cargo/env.fish"
