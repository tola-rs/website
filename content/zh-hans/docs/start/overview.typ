#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, doc-cards

#tola-meta((
  title: "概览",
  description: "了解 Tola 如何用一个 Typst 入口程序生成静态站点，以及整体构建流程。",
  order: 0,
))

#title()

Tola 是基于 #link("https://typst.app/")[Typst] 的静态站点生成器。整座站点由一个 Typst 入口程序（默认 `site.typ`）控制：页面发现、元数据校验、路由映射、模板排版与数据聚合都在同一种语言里完成。

= 站点入口 <site-entry>

在 Tola 中，入口程序编译为一个 Typst Bundle，由它决定要产出哪些文件。下面这段 `site.typ` 直接声明了首页和关于页：

```typst
#let shell(body) = html.main(class: "page", body)

#document("index.html", format: "html", title: "首页")[
  #shell[
    #title[你好，Tola]

    查看 #link("/about/")[关于页]。
  ]
]

#document("about/index.html", format: "html", title: "关于")[
  #shell[
    #title[关于]

    $ integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2 $
  ]
]
```

执行 `tola build` 后，发布目录（默认 `public/`）下会写出 `index.html` 与 `about/index.html`，分别对应路由 `/` 和 `/about/`。

当页面数量增多后，通常把正文拆到 `content/` 目录，在 `site.typ` 中用 `all-sources()` 扫描并循环 `#include` 进模板。因为整座站点在同一个编译上下文里构建，页内目录、跨文档链接、反向链接和全站断链检查都不需要借助正则拼接或外部插件。

= 工作方式 <architecture>

```mermaid
flowchart LR
  accTitle: Tola 站点工作方式
  accDescr: 编写正文、模板与资源后，通过 dev 实时预览、check 全站校验，最后用 build 输出 HTML、PDF、订阅源与静态资源。
  subgraph write["你编写的文件"]
    direction TB
    cfg["tola.toml\n配置与模块"]
    src["content/*.typ\n文章与元数据"]
    tpl["site.typ / 主题\n模板与静态资源"]
  end
  subgraph cli["常用命令"]
    direction TB
    dev["tola dev\n保存即热更新"]
    chk["tola check\n查断链 · 锚点 · 冲突"]
    bld["tola build\n输出完整站点"]
  end
  subgraph out["站点产物（public/）"]
    direction TB
    html["HTML 页面与 PDF"]
    feed["RSS / Atom / Sitemap"]
    res["图片 · 图标 · 样式与索引"]
  end
  cfg --> dev
  src --> dev
  tpl --> dev
  dev -.-> chk
  chk --> bld
  bld --> html
  bld --> feed
  bld --> res
```

- 语义化 HTML 与原生公式：`= 标题`、`#link(...)`、列表和表格直接导出为对应 HTML 元素；行内与块级公式默认导出标准 MathML，浏览器无需加载额外前端脚本：

  $ integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2 $

- 发布前整站验收：写入 `public/` 之前，Tola 会合并 Bundle 产物、静态资源与钩子输出，统一检查路径冲突、站内断链、资源声明和页内锚点。
- 内置工具链：单个二进制自带固定版本的 Typst 编译器与 Nushell 运行时，站点的辅助脚本、图片裁剪与诊断输出在 macOS、Linux、Windows 上保持一致。
- 模块化扩展：包含 `tola-module.toml` 的目录可以封装组件库、整站主题、命名查询、CLI 子命令与初始化器；官方内置了 `tailwind` 和 `resize-images` 两个常用模块。

#callout(title: "关于 Typst 版本")[
  Typst 的 HTML 与 Bundle 导出仍在演进中。每个 Tola 发行版都绑定了匹配的 Typst 和 Nushell 版本，运行 `tola --version` 可查看当前版本。
]

= 阅读顺序 <reading-order>

#doc-cards((
  (
    step: "01",
    title: "安装与上手",
    body: [安装二进制、初始化第一个站点并熟悉常用开发命令。],
    href: "/docs/start/installation/",
  ),
  (
    step: "02",
    title: "核心概念",
    body: [理解构建管线、Typst 语法、路由映射与元数据校验。],
    href: "/docs/concepts/",
  ),
  (
    step: "03",
    title: "建站指南",
    body: [按需查阅导航、公式图表、资源样式、搜索、订阅源与部署。],
    href: "/docs/guides/",
  ),
  (
    step: "04",
    title: "扩展与参考",
    body: [编写模块与钩子，或查阅完整配置表与内置包签名。],
    href: "/docs/reference/",
  ),
))
