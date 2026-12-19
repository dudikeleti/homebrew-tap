# Homebrew tap for DumpMiner

[DumpMiner](https://github.com/dudikeleti/DumpMiner) opens a .NET memory or crash
dump and shows what went wrong, with the evidence from the dump behind each
claim. This tap installs it on Macs with Apple silicon through
[Homebrew](https://brew.sh).

## Install

```shell
brew install --cask dudikeleti/tap/dumpminer
```

The cask installs `DumpMiner.app` into `/Applications` and links `dumpminer`, the
command-line tool and MCP server inside the app, into Homebrew's `bin` folder, so
a terminal or an MCP client finds it. It needs macOS 14 or later on Apple
silicon.

Naming the cask in full, as above, adds this tap and trusts only this cask:
Homebrew runs nothing else from the tap until you trust it
([Tap trust](https://docs.brew.sh/Tap-Trust)).

## Gatekeeper

DumpMiner is signed ad hoc and not notarized by Apple. macOS refuses to open such
an app while it carries the quarantine attribute that Homebrew, like a browser,
puts on what it downloads. This cask removes that attribute from the app once it
is installed, and says so as it installs. Homebrew's own cask repository does not
accept apps that fail Gatekeeper's checks, which is why DumpMiner has a tap of
its own.

What checks the download instead: Homebrew installs the app only when the
`.dmg`'s SHA-256 checksum is the one in the cask, which is the checksum that the
release lists in its `SHA256SUMS`. To check where the file was built, download it
and run
`gh attestation verify DumpMiner_<version>_aarch64.dmg --repo dudikeleti/DumpMiner`
([Checking a download](https://github.com/dudikeleti/DumpMiner/blob/master/docs/install.md#checking-a-download)).

## Update and uninstall

```shell
brew upgrade --cask dumpminer            # to the latest release
brew uninstall --cask dumpminer          # removes the app and the link
brew uninstall --cask --zap dumpminer    # also deletes its settings, its log and the symbol cache
brew untap dudikeleti/tap                # then removes this tap
```

Homebrew trusts the cask while it is installed. Once you uninstall it, Homebrew
warns that the tap is not trusted until you remove the tap.

## How the cask is kept up to date

The [Update](.github/workflows/update.yml) workflow looks for a new DumpMiner
release every three hours. For a new version, it takes the `.dmg`'s checksum
from the release's `SHA256SUMS`, checks the file against it and against its
build provenance, installs and runs the updated cask on a macOS runner, and only
then commits it. The [Test](.github/workflows/test.yml) workflow installs, runs
and uninstalls the cask on every change.

## License

[Apache-2.0](LICENSE), as DumpMiner.
