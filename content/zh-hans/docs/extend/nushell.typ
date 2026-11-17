#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "Nushell 脚本",
  description: "使用内置 Nushell 运行时、tola 标准库、@tola-scripts 工具与交互式选择器编写站点脚本。",
  order: 30,
))

#title()

Tola 内置了固定版本的 Nushell 运行时，且启动时不加载宿主机上的个人 Nu 配置或外部插件，使构建钩子、数据脚本和模块命令在不同机器上行为一致。浏览器端交互仍使用 JavaScript。

= 运行方式 <runtime>

`tola nu` 可运行本地 `.nu` 文件、内置脚本 `@tola-scripts/<名称>` 或声明了 `[nu] entry` 的模块入口 `@tola-modules/<别名>`：

```nu
# tools/greet.nu
# 按名字生成问候语
def main [name: string, --upper] {
  let msg = $"Hello, ($name)!"
  if $upper { $msg | str upcase } else { $msg }
}
```

```sh
tola nu tools/greet.nu "Tola" --upper
tola nu tools/greet.nu --help
```

Tola 选项（如 `--config FILE`、`--stdin`）必须放在脚本入口之前，脚本自身的参数放在入口之后（`tola nu` 不支持独立 Nu 的 `-c` 标志）。需要接收管道标准输入时传入 `--stdin`，并在脚本内用 `$in | from json` 显式解码。

直接执行磁盘上的 `.nu` 文件时，保留调用者的当前工作目录并向上查找 `tola.toml`；执行模块子命令或 `@tola-modules/<别名>` 时，工作目录固定为站点根目录。两者均不触发构建钩子。

模块清单中配置 `[nu] entry = "tools/mod.nu"` 后，其他脚本可通过 `use tola-modules <别名>` 导入其中 `export def` 的函数；只有同时导出了 `export def main` 时，才可直接通过 `tola nu @tola-modules/<别名>` 运行。

= 内置 `tola` 库 <libraries>

运行 `tola nu --help` 可列出当前环境可用的全部库：

#table(
  columns: (auto, 1fr),
  table.header([导入], [用途]),
  [`use tola get-site`], [读取站点配置、`options` 与目录路径。],
  [`use tola get-module`], [在模块上下文中读当前实例，或 `get-module <别名>` 读指定模块。],
  [`use tola query`], [执行模块查询（`<别名>.<名称>`）或独立 `.typ` 查询文件。],
  [`use tola get-context`], [读取完整调用上下文（路径、选项、阶段、`reportPath`）。],
  [`use tola get-hook`], [读取钩子阶段与目录，或 `get-hook --rerun-on-digest` 取输入摘要。],
  [`use tola get-assets`], [在源发现后的钩子中读取静态资产快照（支持 `--module`/`--include`/`--exclude`）。],
  [`use tola get-init`], [在 `[init]` 初始化器中读取暂存输出目录、目标目录与交互标志。],
  [`use tola diagnostic`], [`make`、`submit`（钩子/模块命令）与 `render`（独立脚本）结构化诊断。],
  [`use tola image`], [免外部工具读取图片 `metadata` 与执行 `resize`（支持光栅图与 SVG）。],
  [`use tola terminal`], [终端交互式表格选择器 `pick`。],
  [`use tola syntax-highlight`], [为终端预览提供语法高亮。],
  [`use tola-modules <别名>`], [导入已配置模块的公共 Nu 函数。],
)

例如，直接用内置 `image` 库缩放和转换图片：

```nu
use tola image
image resize photo.png --output thumb.webp --width 640 --format webp
```

只指定宽或高之一会保持宽高比，同时指定宽高则按比例填满并裁剪（用 `--anchor` 指定锚点）。目标目录需已存在，且不会覆盖已有文件。

= 内置脚本 <scripts>

这三个内置脚本可直接从终端或外部流水线调用：

```sh
tola nu @tola-scripts/image metadata photo.png
tola nu @tola-scripts/image resize photo.png -o preview.webp --width 640 --format webp
tola check --json | tola nu --stdin @tola-scripts/diagnostic render
```

完整选项见 #link("/docs/reference/scripts/")[内置脚本] 参考。

= 交互式选择器 <tui>

编写面向作者的交互式模块命令时，可组合 `terminal pick` 与 `syntax-highlight`（不要在无人值守的构建钩子中调用）：

```nu
use tola [terminal syntax-highlight]

let rows = [
  {name: "概览", file: "content/zh-hans/docs/start/overview.typ"}
  {name: "快速上手", file: "content/zh-hans/docs/start/quick-start.typ"}
]

let picked = (
  $rows
  | terminal pick --columns [name] --fuzzy
      --preview {|row| open --raw $row.file | syntax-highlight typst }
)
if ($picked | is-not-empty) { $picked | first }
```

`pick` 返回所选行的原始记录列表（保留未显示的列），取消或空列表时返回 `[]`；加 `--multi` 支持空格多选。预览闭包应保持只读。

= 测试 <conventions>

- 参数与副作用：给 `def main` 写明参数类型与上方注释即可自动生成 `--help`。不要在文件末尾手动调用 `main`，也不要在顶层写文件，以免 `--help` 触发副作用；进度日志输出到 `print --stderr`，避免污染 stdout 的结构化输出。
- 数据与文件：在管线中保持 record/table，只在写盘或跨进程传递时用 `to json | save --raw $dest`；读取文本或 Typst 源码用 `open --raw`，仅在确需覆盖时传 `save --force`。
- 子进程与路径：调用外部程序使用 `^$prog ...$args` 并用 `| complete` 检查 `$r.exit_code`；递归调用 Tola 用 `$env.TOLA_EXECUTABLE` 并透传 `--config` 与 `--offline` / `--pure`。路径拼接用 `path join`，脚本旁附带的文件用 `$env.FILE_PWD` 或 `path self` 定位，站点文件用 `(get-site).root`。

可复用函数直接用 Nu 标准库 `std/assert` 编写单元测试，并通过 `tola nu` 在同一运行时下执行：

```nu
use std/assert
use ./helpers.nu slug-name

def main [] {
  assert equal (slug-name "Hello Tola") "hello-tola"
}
```

#callout(title: "编辑器补全")[
  运行 `tola editor setup vscode --nu` 或 `tola editor setup helix --nu` 启用 `tola nu --lsp`，编写脚本和钩子时即可获得 `use tola ...` 补全与诊断。
]
