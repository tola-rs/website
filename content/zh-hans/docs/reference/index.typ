#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": doc-cards

#tola-meta((
  title: "参考手册",
  description: "在线参考入口、终端 tola help 离线查阅与 JSON 导出，以及 tola skill 指南。",
  order: 0,
))

#title()

在线参考页由本机 `tola help --all --format json` 自动生成，与当前版本保持同步。

#doc-cards((
  (
    icon: "sliders-horizontal",
    title: "配置项",
    body: [`tola.toml` 全部 19 个配置表的字段、默认值与示例。],
    href: "/docs/reference/config/",
  ),
  (
    icon: "package",
    title: "内置包",
    body: [17 个 `@tola/*` 内置 Typst 包的函数签名、参数与方法。],
    href: "/docs/reference/packages/",
  ),
  (
    icon: "terminal",
    title: "内置脚本",
    body: [`@tola-scripts/*` 内置 Nushell 工具的子命令与选项。],
    href: "/docs/reference/scripts/",
  ),
))

= `tola help` <tola-help>

在任意目录下都可离线查阅完整参考（加 `--lang zh` 切换简体中文）：

#table(
  columns: (auto, 1fr),
  table.header([目标], [命令]),
  [交互式浏览与搜索], [`tola help -i`（`→` 展开、`/` 搜索、`Tab` 切结果、`Enter` 打开、`q` 返回）],
  [CLI 子命令选项], [`tola build --help`],
  [分类目录], [`tola help config` / `tola help package` / `tola help scripts`],
  [单个配置表], [`tola help --lang zh "[build]"`],
  [单个包或导出], [`tola help --lang zh "@tola/address" output-of output-url`],
  [内置脚本命令], [`tola help --lang zh "@tola-scripts/image" resize`],
)

= 导出格式 <export>

`tola help` 支持输出终端文本（加 `--no-pager` 跳过分页器）、Markdown 与结构化 JSON：

```sh
# 导出单页 Markdown
tola help --lang zh --format markdown "@tola/image"

# 一次导出完整参考目录（配置表 + 内置包 + 内置脚本）
tola help --all --lang zh --format json --pretty
```

本站参考手册页即通过 `tools/export-reference.nu` 在 `before-build` 钩子中调用上述 `--all --format json` 命令生成。

= `tola skill` <tola-skill>

`tola skill` 提供按任务组织的写作与配置指南，可在终端分节阅读，或导出为 Markdown 文件：

```sh
tola skill --list
tola skill site assets files
tola skill modules theme --all

# 导出 Markdown（自动建目录，不覆盖已有文件）
tola skill --all -o tola-skill.md
tola skill modules --all -o tola-modules.md
```

带有文档命令的模块同样支持这套分节参数，例如本站的 `tola docs guide --list`。
