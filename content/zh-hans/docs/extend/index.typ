#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "扩展开发",
  description: "挂载和编写模块与主题、配置多阶段构建钩子、使用内置 Nushell 环境与优化大型站点构建性能。",
  order: 0,
))

#title()

需要复用主题、接入前端工具链或扩展构建流程时，从下面几篇入手。

#let _icons = (
  "/docs/extend/modules/": "blocks",
  "/docs/extend/authoring-modules/": "package-plus",
  "/docs/extend/hooks/": "plug",
  "/docs/extend/nushell/": "terminal",
  "/docs/extend/performance/": "gauge",
)

#context {
  let page = current-page()
  let group = sections(page.locale.tag, omit: page.key).find(s => s.pages.first().key.starts-with(page.key))
  if group != none {
    doc-cards(group.pages.map(target => (
      icon: _icons.at(target.key, default: "file-text"),
      title: target.meta.title,
      body: target.meta.description,
      href: target.key,
    )))
  }
}
