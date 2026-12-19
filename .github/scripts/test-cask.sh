#!/usr/bin/env bash
# Installs the dumpminer cask from this tap as a person would, checks that the app starts and that `dumpminer` runs from
# Homebrew's bin folder at the cask's version, then uninstalls it with --zap and checks that nothing is left.
#
#   test-cask.sh <tap>/dumpminer
#
# Each step that could wait for a dialog nobody on a runner can answer has a time limit.

set -uo pipefail

if [[ $# -ne 1 ]]; then
    echo "usage: test-cask.sh <user>/<tap>/dumpminer" >&2
    exit 2
fi
cask=$1
failed=0
app=/Applications/DumpMiner.app
bin="$(brew --prefix)/bin/dumpminer"

fail() {
    echo "::error::$*"
    failed=1
}

# Runs a command for at most some seconds; exit code 142 means it was stopped.
limited() {
    local seconds=$1
    shift
    perl -e 'alarm shift; exec @ARGV or die "cannot run $ARGV[0]: $!\n"' "$seconds" "$@"
}

quarantine() {
    xattr -p com.apple.quarantine "$1" 2>/dev/null || echo "none"
}

echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m); $(brew --version | head -n 1)"
spctl --status

echo "::group::brew install --cask $cask"
if ! brew install --cask "$cask"; then
    echo "::endgroup::"
    fail "brew install --cask $cask failed."
    exit 1
fi
echo "::endgroup::"

version=$(brew info --cask --json=v2 "$cask" | python3 -c 'import json, sys; print(json.load(sys.stdin)["casks"][0]["version"])')
echo "Cask version: $version"
[[ -n $version ]] || fail "brew info does not give the cask's version."

[[ -d $app ]] || fail "$app is missing."
[[ -L $bin ]] || fail "$bin is not a link."
echo "$bin -> $(readlink "$bin")"
echo "Quarantine attribute on the app: $(quarantine "$app")"
echo "Quarantine attribute on its dumpminer: $(quarantine "$app/Contents/Resources/host/dumpminer")"
if [[ -n $(xattr -r "$app" 2>/dev/null | grep com.apple.quarantine) ]]; then
    fail "A file in $app still carries the quarantine attribute."
fi
codesign --verify --deep --strict --verbose=2 "$app" || fail "codesign --verify failed on $app."

printed=$(limited 60 "$bin" --version 2>&1)
code=$?
echo "dumpminer --version (exit code $code): $printed"
[[ $code -eq 0 ]] || fail "dumpminer --version failed."
[[ $printed == *"$version"* ]] || fail "dumpminer --version does not print $version."

# `dumpminer` from PATH, as a terminal or an MCP client starts it.
found=$(command -v dumpminer)
[[ $found == "$bin" ]] || fail "PATH finds dumpminer at $found, not at $bin."

limited 30 open -a "$app"
started=""
for ((i = 0; i < 120; i++)); do
    if started=$(pgrep -lf 'DumpMiner[.]app/Contents/MacOS/dumpminer-desktop'); then
        break
    fi
    sleep 0.5
done
if [[ -n $started ]]; then
    echo "The app started: $started"
    sleep 10
    pgrep -lf 'DumpMiner[.]app/Contents/Resources/host/dumpminer' || echo "No host process yet."
    echo "Files the app made in ~/Library:"
    find ~/Library -maxdepth 2 \( -iname '*dumpminer*' -o -path '*/Application Support/DumpMiner' \) 2>/dev/null
    osascript -e 'quit app "DumpMiner"' || true
    sleep 3
    pkill -9 -f 'DumpMiner[.]app/Contents/' || true
else
    fail "The app did not start within 60 s."
fi

# The short name, as the tap's README tells people to upgrade and uninstall, works once the cask is installed.
echo "::group::brew upgrade and uninstall by the short name"
others=$(brew outdated --cask 2>&1)
echo "$others"
[[ $others != *"not trusted"* ]] || fail "Homebrew warns about an untrusted tap after the install."
brew upgrade --cask dumpminer || fail "brew upgrade --cask dumpminer failed."
brew uninstall --cask --zap dumpminer || fail "brew uninstall --cask --zap dumpminer failed."
echo "::endgroup::"
[[ ! -e $app ]] || fail "$app is still there after uninstalling."
[[ ! -L $bin ]] || fail "$bin is still there after uninstalling."
left=$(find ~/Library -maxdepth 2 \( -iname '*dumpminer*' -o -path '*/Application Support/DumpMiner' \) 2>/dev/null)
if [[ -n $left ]]; then
    fail "Left after --zap: $left"
fi

exit "$failed"
