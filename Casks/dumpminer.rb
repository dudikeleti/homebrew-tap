cask "dumpminer" do
  version "2.0.0"
  sha256 "0eb6e5ae83b91080f5ba3744c8a64ebb85bfa7a645ed1012ab974fae0b6553d5"

  url "https://github.com/dudikeleti/DumpMiner/releases/download/v#{version}/DumpMiner_#{version}_aarch64.dmg"
  name "DumpMiner"
  desc "Memory and crash dump analysis for .NET"
  homepage "https://github.com/dudikeleti/DumpMiner"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "DumpMiner.app"
  binary "#{appdir}/DumpMiner.app/Contents/Resources/host/dumpminer"

  # The app is signed ad hoc and not notarized, so Gatekeeper would refuse to open it while it carries the quarantine
  # attribute of the download. The caveats say that this cask removes it.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/DumpMiner.app"]
  end

  zap trash: [
    "~/Library/Application Support/DumpMiner",
    "~/Library/Application Support/io.github.dudikeleti.dumpminer",
    "~/Library/Caches/io.github.dudikeleti.dumpminer",
    "~/Library/HTTPStorages/io.github.dudikeleti.dumpminer",
    "~/Library/Logs/io.github.dudikeleti.dumpminer",
    "~/Library/Preferences/io.github.dudikeleti.dumpminer.plist",
    "~/Library/Saved Application State/io.github.dudikeleti.dumpminer.savedState",
    "~/Library/WebKit/io.github.dudikeleti.dumpminer",
  ]

  caveats <<~EOS
    DumpMiner is signed ad hoc and not notarized by Apple. This cask removed the
    quarantine attribute from #{appdir}/DumpMiner.app, so macOS opens it
    without asking. Homebrew checked the download against the release's
    SHA-256 checksum, which this cask holds.

    `dumpminer`, the command-line tool and MCP server, is the one inside the app.
  EOS
end
