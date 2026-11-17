#import "@tola/source:0.0.0": tola-meta
#import "@tola/address:0.0.0": output-url
#import "@tola-modules/docs:0.0.0": callout, current-page, doc-cards, sections

#tola-meta((
  title: "文档",
  description: "Tola 站点开发文档：安装、核心概念、建站指南、模块扩展与参考手册。",
  order: 0,
))

#title()

#callout(kind: "warning", title: "编写中")[
  当前文档内容尚未完善，后续可能还会大幅度修正与编辑。
]

这里收录了使用 Tola 构建、定制和部署静态站点的全部说明。初次接触建议从 #link("/docs/start/overview/")[概览] 和 #link("/docs/start/quick-start/")[快速上手] 开始；查阅具体配置项或包函数签名可直接打开 #link("/docs/reference/")[参考手册]。

#doc-cards((
  (
    step: "01",
    title: "开始使用",
    body: [安装二进制、创建第一个站点、熟悉日常命令与编辑器配置。],
    href: "/docs/start/overview/",
  ),
  (
    step: "02",
    title: "核心概念",
    body: [构建管线、Typst 基础语法、路径与 URL 规则、元数据校验。],
    href: "/docs/concepts/",
  ),
  (
    step: "03",
    title: "建站指南",
    body: [页面导航、Typst 排版与查询、资源样式与搜索、数据与发布。],
    href: "/docs/guides/",
  ),
  (
    step: "04",
    title: "扩展开发",
    body: [使用和编写模块、配置多阶段构建钩子、内置 Nushell 与构建性能。],
    href: "/docs/extend/",
  ),
  (
    step: "05",
    title: "参考手册",
    body: [`tola.toml` 配置项、`@tola/*` 内置包签名与 `@tola-scripts/*` 脚本选项。],
    href: "/docs/reference/",
  ),
))

#let _reference-roots = (
  "/docs/reference/",
  "/docs/reference/config/",
  "/docs/reference/packages/",
  "/docs/reference/scripts/",
)

#context {
  let page = current-page()
  for group in sections(page.locale.tag, omit: page.key) [
    #let group-id = group.pages.first().segments.at(1, default: none)
    #let group-index = if group-id != none { "/docs/" + group-id + "/" } else { none }
    #let targets = if group.pages.any(item => item.key.starts-with("/docs/reference/")) {
      group.pages.filter(item => item.key in _reference-roots)
    } else {
      group.pages.filter(item => item.key != group-index)
    }
    #heading(level: 1, group.title)#if group-id != none { label(group-id) }

    #for target in targets [
      - #link(output-url(target.output))[#target.meta.title]：#target.meta.description
    ]
  ]
}
