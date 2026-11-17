#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "核心概念",
  description: "Tola 的构建管线、Typst 网页语法、路径与 URL 规则以及元数据校验。",
  order: 0,
))

#title()

这一部分介绍 Tola 站点背后的基本模型：构建如何执行、如何用 Typst 编写网页内容、源文件如何映射到浏览器 URL，以及怎样校验页面元数据。

#context {
  let page = current-page()
  let group = sections(page.locale.tag, omit: page.key).find(s => s.pages.first().key.starts-with(page.key))
  if group != none {
    doc-cards(group
      .pages
      .enumerate()
      .map(((i, target)) => (
        step: if i + 1 < 10 { "0" + str(i + 1) } else { str(i + 1) },
        title: target.meta.title,
        body: target.meta.description,
        href: target.key,
      )))
  }
}
