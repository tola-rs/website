#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "Extend",
  description: "Use and author modules and themes, configure multi-stage build hooks, run embedded Nushell scripts, and tune build performance.",
  order: 0,
))

#title()

Reuse themes, integrate external toolchains, and customize the build pipeline.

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
