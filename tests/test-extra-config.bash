#!/bin/bash
# Test: ETC_EXTRA_TOPLEVEL / ETC_EXTRA_TABLES are injected into the rendered
# chezmoi config, and the resulting file is valid TOML for chezmoi.
#
# Contract:
#   ETC_EXTRA_TOPLEVEL - whole top-level TOML lines, placed before the first
#                        table (e.g. `encryption = "age"`).
#   ETC_EXTRA_TABLES   - complete table sections, appended at end of file
#                        (e.g. `[git]` / `[age]`).
# Both are substituted verbatim by envsubst; unset means no injection.

source "$(dirname "$0")/common.bash"

export ETC_APP=chezetc
export ETC_DIR="$REPO_ROOT"
export MOI_SRC_DIR="$XDG_DATA_HOME/chezetc"
export MOI_DST_DIR="/etc"

mkdir -p "$HOME" "$MOI_SRC_DIR"

render() { envsubst < "$REPO_ROOT/chezmoi.toml"; }

# 1. Unset: placeholders must render to empty lines, not leak into the output.
#    Match the '$' to avoid matching the bare variable names mentioned in comments.
unset ETC_EXTRA_TOPLEVEL ETC_EXTRA_TABLES
plain=$(render)
if grep -qF '$ETC_EXTRA_' <<< "$plain"; then
    fail "placeholder left unrendered when unset"
else
    pass "no placeholder left when unset"
fi

# 2. Injected top-level key and table sections appear verbatim.
#    Cover a generic table ([github]) as well as the age/git ones, so the
#    injection path is tested beyond the current chezetc-omni usage.
#    Anchored patterns avoid matching the example text in comments.
export ETC_EXTRA_TOPLEVEL='encryption = "age"'
export ETC_EXTRA_TABLES=$'[git]\nautoCommit = true\nautoPush = false\n[age]\nidentity = "/root/.config/age/keys.txt"\n[github]\nrefreshPeriod = 43200000000000'
cfg="$WORKDIR/injected.toml"
render > "$cfg"

grep -qE '^encryption = "age"$' "$cfg" \
    && pass "top-level key injected" \
    || fail "top-level key missing"

grep -qE '^\[git\]$' "$cfg" && grep -qF 'autoCommit = true' "$cfg" \
    && pass "table section injected" \
    || fail "table section missing"

grep -qE '^\[age\]$' "$cfg" && grep -qF 'identity = "/root/.config/age/keys.txt"' "$cfg" \
    && pass "second table section injected" \
    || fail "second table section missing"

grep -qE '^\[github\]$' "$cfg" && grep -qE '^refreshPeriod = 43200000000000$' "$cfg" \
    && pass "generic table section injected" \
    || fail "generic table section missing"

# 3. The rendered config must parse as chezmoi config, and the injected
#    generic table must be visible to chezmoi.
if command -v chezmoi >/dev/null 2>&1; then
    if chezmoi --config "$cfg" dump-config >"$WORKDIR/dump.json" 2>"$WORKDIR/chezmoi-err"; then
        pass "chezmoi accepts injected config"
        grep -qE '"refreshPeriod": *43200000000000' "$WORKDIR/dump.json" \
            && pass "chezmoi exposes injected [github] table" \
            || fail "chezmoi did not expose injected [github] table"
    else
        cat "$WORKDIR/chezmoi-err" >&2
        fail "chezmoi rejected injected config"
    fi
else
    printf 'SKIP: chezmoi not installed, TOML validation skipped\n' >&2
fi

echo >&2
printf "${GREEN}All tests passed!${NC}\n" >&2
