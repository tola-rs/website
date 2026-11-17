#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "命令行",
  description: "常用开发、校验、排错与格式化命令，以及编辑器的 LSP 与 Nushell 集成配置。",
  order: 30,
))

#title()

所有站点命令都会从当前目录向上查找最近的 `tola.toml`。如果要操作其他位置的站点，用 `-C` 指定配置文件路径：

```sh
tola inspect -C ../docs-site/tola.toml config
```

= 常用命令 <commands>

#table(
  columns: (auto, 1fr),
  table.header([命令], [用途]),
  [`tola dev`], [启动本地开发服务器，监听文件变更并自动重建。],
  [`tola check`], [编译并校验输出路径与站内引用，不写入发布目录。],
  [`tola preview`], [按生产配置一次性构建并在内存中提供本地预览。],
  [`tola build`], [校验通过后将完整站点写入发布目录（默认 `public/`）。],
  [`tola fmt`], [按 `[formatter]` 规则格式化站点 Typst 源码（加 `--check` 仅检查）。],
  [`tola doctor`], [检查站点配置、路径、钩子与外部工具状态。],
)

== 本地开发服务 <dev-server>

```sh
tola dev              # 默认监听 127.0.0.1:5277
tola dev --port 0     # 由系统分配空闲端口
tola dev --no-reuse   # 强制每次重建重跑钩子
tola dev --json       # 以每行一条 JSON 事件输出构建状态
```

重建出错时，`tola dev` 会继续提供上一次成功的页面，终端会打印完整诊断。外部脚本若需联动开发构建，可监听 `tola dev --json` 的标准输出，事件包括 `server-ready`、`build-finished` 和 `hook-finished`（在 Nu 中用 `lines | each {|line| $line | from json }` 解析）。

== 校验与构建 <check-and-preview>

```sh
tola check --no-hooks               # 跳过构建钩子，复用磁盘上已有生成物
tola check --no-build               # 仅检查自有 Typst 源语法，不编译与查断链
tola check --json --pretty          # 输出含页面、路由、引用与诊断的 JSON
tola preview --base-path /docs/     # 临时覆盖子路径前缀进行生产预览
tola build -o public-review         # 写入项目内另一个发布目录
```

#callout(title: "-o 输出目录保护")[
  `tola build -o <目录>` 要求目标目录位于项目内，且为空或已包含同一站点的 Tola 发布记录，防止误填路径覆盖其他目录。
]

= 排查问题 <troubleshooting>

遇到页面缺失、配置不生效或资源找不到时，可按现象运行对应只读命令：

#table(
  columns: (auto, auto, 1fr),
  table.header([现象], [排查命令], [常见原因]),
  [新增页面没有生成],
  [`tola inspect sources`],
  [扩展名不是小写 `.typ`、位于隐藏目录/符号链接，或被 `draft: true` 过滤。],

  [配置或钩子顺序不符],
  [`tola inspect config --mode dev`],
  [`include` 合并覆盖顺序，或钩子的 `dev` / `enabled-by` 设置。],

  [SVG / PDF 缺字], [`tola inspect fonts`], [字体未放入 `[typst.fonts]`，或 `--pure` 屏蔽了系统字体。],
  [图标名称报错], [`tola inspect icons`], [集合名拼错，或模块内未绑定 `icon.with(module: get-module().name)`。],
  [本地外部工具异常], [`tola doctor`], [钩子依赖的外部命令不在 `PATH`，或目录路径配置有误。],
)

所有 `inspect` 子命令均支持 `--json`（可配合 `--pretty`）。需要更细的执行轨迹时，附加 `-v` / `-vv` 或 `--log-file debug.log`。

= 编辑器与 LSP <editor-setup>

Tola 内置面向站点的 Typst 语言服务器（`tola lsp`）和 Nushell 语言服务器（`tola nu --lsp`），提供补全、悬停文档、跳转定义、重命名与实时诊断。

```sh
tola editor setup --list
tola editor setup vscode --dry-run
tola editor setup vscode
```

- `tola editor setup <editor>` 会生成内置包声明并合并工作区配置（如 `vscode`、`helix`），不覆盖已有其他设置。
- 附加 `--nu`（如 `tola editor setup helix --nu`）可同时启用嵌入式 Nushell LSP。
- 升级 Tola 后运行一次 `tola editor packages` 刷新编辑器所用的内置包声明。
- 其他支持 LSP 的编辑器可运行 `tola editor template <editor>` 参考配置，或直接连接 `tola lsp`（工作区不含 `tola.toml` 时使用默认配置）。
- `tola fmt` 与 `tola lsp` 共用 `tola.toml` 中的 `[formatter]` 设置。

= 其他子命令 <more-commands>

- `tola help` / `tola help -i`：离线终端参考手册与交互式浏览（见 #link("/docs/reference/")[参考手册]）。
- `tola skill --list`：按任务查阅写站指南，或导出 Markdown 文件。
- `tola <模块别名> --help`：查看已配置模块注册的子命令（例如本站的 `tola docs guide`）。
- `tola query`：执行模块命名查询或读取独立 `.typ` 文件中的 `#metadata(...)`。
- `tola nu`：使用嵌入式 Nushell 运行脚本或调用 `@tola-scripts/*`。
- `tola update` / `tola vendor`：刷新 `tola.lock` 与打包离线依赖。
- `tola module check` / `tola module pack`：校验与打包独立模块。
- `tola completions` / `tola manpage`：生成 Shell 自动补全与 man 手册页。
