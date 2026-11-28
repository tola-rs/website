#import "@tola/source:0.0.0": tola-meta
#import "@tola/module:0.0.0": get-module
#import "@tola-modules/docs:0.0.0": code-group

#let docs-options = get-module("docs").options
#let versions = docs-options.versions
#let release-tag = "v" + versions.tola

#tola-meta((
  title: "Installation",
  description: "Install Tola via install script, prebuilt archive, Cargo, or Nix Flake and verify your local setup.",
  order: 10,
))

#title()

This documentation targets #raw(release-tag). The single Tola binary bundles matching Typst and Nushell runtimes, so neither needs to be installed separately.

= Install script <script>

The script downloads Tola from `releases.tola.build`, verifies its SHA-256 checksum, and installs it to `~/.local/bin`.

#code-group(
  (
    (
      label: "macOS / Linux",
      body: [```sh
      curl -fsSL https://tola.build/install.sh | sh
      ```],
    ),
    (
      label: "Windows (PowerShell)",
      body: [```powershell
      irm https://tola.build/install.ps1 | iex
      ```],
    ),
  ),
  label: "Install scripts",
)

Environment variables supported by the scripts:

- `TOLA_VERSION` pins a specific tag. The default is the latest stable release.
- `TOLA_DOWNLOAD_BASE_URL` selects a mirror. To use GitHub Releases, set it to `https://github.com/tola-rs/tola-ssg/releases/download` and set `TOLA_VERSION`.
- `TOLA_INSTALL_DIR`: target directory; defaults to `~/.local/bin`.
- `TOLA_LIBC`: on Linux, choose `musl` (default) or `gnu`.

= Prebuilt archives <prebuilt>

Alternatively, download an archive and `checksums.txt` directly from #link(docs-options.repository + "/releases")[GitHub Releases]:

- macOS (Apple Silicon)
- Linux (x86_64 / ARM64, `musl` and `gnu`)
- Windows (x86_64)

Extract the archive and place `tola` (`tola.exe` on Windows) in a directory on your `PATH`.

= Build from source <from-source>

Check out the matching git tag and install with Cargo from the repository root:

```sh
cargo install --locked --path .
```

= Nix Flake <nix-flake>

The repository ships a `flake.nix` at the root that you can pin to a tag or commit in your flake inputs. Binary caches are hosted on #link("https://tola.cachix.org")[Cachix].

= Verify <verify>

Open a new shell and run:

```sh
tola --version
```

The output prints Tola along with its bundled Typst and Nushell versions.
If the command is not found, verify that the install directory is on `PATH` and reload your shell.
