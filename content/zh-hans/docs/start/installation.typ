#import "@tola/source:0.0.0": tola-meta
#import "@tola/module:0.0.0": get-module
#import "@tola-modules/docs:0.0.0": code-group

#let docs-options = get-module("docs").options
#let versions = docs-options.versions
#let release-tag = "v" + versions.tola

#tola-meta((
  title: "安装",
  description: "通过安装脚本、预编译归档、Cargo 或 Nix Flake 安装 Tola，并验证本地环境。",
  order: 10,
))

#title()

本文档对应 #raw(release-tag)。Tola 单个二进制已内置匹配版本的 Typst 编译器与 Nushell 运行时，不需要单独安装这两者。

= 安装脚本 <script>

脚本从 `releases.tola.build` 下载 Tola，校验 SHA-256 后安装到 `~/.local/bin`。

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
  label: "一键安装命令",
)

支持通过环境变量自定义安装行为：

- `TOLA_VERSION` 指定安装版本，默认获取最新正式版。
- `TOLA_DOWNLOAD_BASE_URL` 指定镜像地址。要从 GitHub Releases 下载，把它设为 `https://github.com/tola-rs/tola-ssg/releases/download`，并指定 `TOLA_VERSION`。
- `TOLA_INSTALL_DIR`：自定义安装目录，默认为 `~/.local/bin`。
- `TOLA_LIBC`：Linux 下可选 `musl`（默认）或 `gnu`。

= 手动下载 <prebuilt>

直接从 #link(docs-options.repository + "/releases")[GitHub Releases] 下载对应平台的归档与 `checksums.txt`：

- macOS（Apple Silicon）
- Linux（x86_64 / ARM64，提供 `musl` 与 `gnu`）
- Windows（x86_64）

解压后将 `tola`（Windows 为 `tola.exe`）放到 `PATH` 包含的目录中。

= 从源码编译 <from-source>

检出对应标签的源码后，在仓库根目录通过 Cargo 安装：

```sh
cargo install --locked --path .
```

= Nix Flake <nix-flake>

仓库根目录提供了 `flake.nix`，可在 flake 输入中固定到所需 tag 或 commit。预编译二进制缓存托管在 #link("https://tola.cachix.org")[Cachix]。

= 验证安装 <verify>

重新打开终端并运行：

```sh
tola --version
```

正常输出会列出 Tola 及其内置的 Typst 与 Nushell 版本。
若提示找不到命令，请检查安装目录是否已加入 `PATH` 并重新加载终端环境。
