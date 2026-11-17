#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "构建模型",
  description: "了解源发现、钩子阶段、Typst Bundle 编译、全站校验与原子发布的完整流程。",
  order: 0,
))

#title()

站点构建由 Tola 宿主与 Typst 入口程序分段配合完成：宿主负责配置合并、源发现、钩子调度、静态资源收集、全站校验和原子发布；入口程序负责筛选内容、计算路由、渲染页面并声明 Bundle 资产。

= 构建管线 <pipeline>

```mermaid
flowchart LR
  accTitle: Tola 构建管线
  accDescr: 准备阶段加载配置、运行 before-build 并扫描内容源；编译阶段执行 Typst Bundle 并汇合静态资源与 generate-outputs；验收阶段按命令分流为预览或原子发布。
  subgraph prep["1. 准备与发现"]
    direction TB
    cfg["tola.toml + include"]
    pre["before-build\n数据 / .typ 源"]
    scan["扫描 content-dir\n解析 tola-meta"]
    cfg --> pre --> scan
  end
  subgraph compile["2. 编译与汇合"]
    direction TB
    bundle["Typst Bundle\ndocument / asset"]
    static["[assets] 静态资源"]
    gen["generate-outputs\n搜索索引 / 后处理"]
    bundle --> gen
    static --> gen
  end
  subgraph verify["3. 验收与出口"]
    direction TB
    check["全站输出图校验"]
    mem["check / preview\n报告或内存服务"]
    pub["build → 原子替换 public/"]
    post["after-publish"]
    check -.-> mem
    check --> pub --> post
  end
  scan --> bundle
  gen --> check
```

从左到右经过三个阶段：

1. 准备与发现：合并 `tola.toml`、`include` 文件与模块清单，先运行 `before-build` 钩子，再扫描 `content-dir` 收集源文件并提取顶层 `tola-meta`。因为 `before-build` 在发现之前执行，钩子生成的 `.typ` 文件也会被正常扫入。
2. 编译与汇合：将 `[build].entry` 编译为一个 Typst Bundle，产出所有 `document(...)`、`asset(...)` 及按需衍生图/图标；同时收集 `[assets]` 静态文件，一并交给 `generate-outputs` 钩子做后处理（如搜索索引、样式编译）。
3. 验收与出口：所有产出汇入同一张输出图，校验输出路径唯一性、站内链接、静态资源引用与页内锚点。`check` 与 `preview` 在此结束；`build` 则原子替换整个 `publish-dir`（同步清除已删除页面的旧文件），最后执行 `after-publish`。

#callout(title: "不要在 public/ 里手写文件")[
  `tola build` 每次都会整目录替换 `publish-dir`，且任一前置步骤失败或被取消时原有发布目录保持不变。需要随站发布的 `CNAME`、`robots.txt` 等文件应放在项目目录中并通过 `[assets]` 声明。
]

= 源发现 <sources-and-entry>

`[build].entry` 决定编译入口，默认指向项目根目录下的 `"site.typ"`；写成 `{ module = "docs" }` 时改用模块提供的主题入口。

入口程序通过 `@tola/source:0.0.0` 的 `all-sources()` 获取 `[build].content-dir`（默认 `content/`）下的源记录：

- 仅收集扩展名为小写 `.typ` 的文件，按完整源路径确定性排序。
- 自动跳过隐藏文件、隐藏目录、符号链接及站点入口文件本身。
- 共享模板、样式和工具函数放在 `content/` 之外，避免被当成内容页扫入。

```typst
#import "@tola/address:0.0.0": join-route, output-of
#import "@tola/source:0.0.0": all-sources

#for source in all-sources() {
  let output = output-of(join-route(source.route-segments))
  document(output, format: "html")[
    #include source.file
  ]
}
```

因为源发现发生在渲染之前、并且整座站点在同一个 Bundle 中求值，入口程序可以自由过滤草稿、排序页面、把同一源文件同时输出为 HTML 与 `format: "pdf"`，或者在循环之外额外生成归档页、标签页与 JSON 索引。

= 构建模式 <build-mode>

`@tola/site:0.0.0` 中的 `site.build-mode` 标明当前所处的运行环境：

#table(
  columns: (auto, 1fr),
  table.header([`site.build-mode`], [场景]),
  [`"dev"`], [`tola dev` 本地开发服务器。],
  [`"prod"`], [`tola build`、`tola check`、`tola preview`。],
  [`none`], [非构建环境：`tola lsp`、`tola query`、`tola inspect`。],
)

```typst
#import "@tola/site:0.0.0": site

#let is-prod = site.build-mode == "prod"
```

= 拆分配置 <split-config>

配置变大后，可以在 `tola.toml` 顶部、第一个 `[table]` 标题之前用 `include` 拆分为多个本地 TOML 文件：

```toml
include = [
  "config/docs.toml",
  "config/reference.toml",
  { path = "config/local.toml", optional = true },
]

[site]
title = "Tola"
```

`include` 列表中的文件路径相对声明它的配置文件解析，而配置值里的站点路径（如 `static/...`、`tools/...`）始终相对 `tola.toml` 所在的站点根目录解析。各文件按声明顺序合并，主 `tola.toml` 最后生效：表按键覆盖，标量与普通数组由后值替换，`[assets]` 与 `[[hooks.*]]` 数组按顺序追加。随时运行 `tola inspect config` 可核对合并结果。

= 多语言 <languages>

在 `[site]` 设置默认语言 `language` 和语言列表 `languages = ["en", "zh-Hans"]` 后，Tola 会把解析好的语言记录（`tag`、`lang`、`script`、`region`）通过 `site.language` 和 `site.languages` 传给 Typst。

#callout(title: "路由与切换由入口或主题决定")[
  Tola 不强制多语言目录结构或 URL 前缀。如何按语言组织源文件目录、映射翻译页与渲染切换菜单，由站点入口或主题实现，见 #link("/docs/guides/navigation/i18n/")[多语言]。
]
