#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "建站指南",
  description: "页面导航、Typst 排版与查询、资源样式与搜索、外部数据、订阅源与部署的完整做法。",
  order: 0,
))

#title()

按具体功能拆分的建站实践，每篇集中解决一个主题。

#let _subgroups = (
  (
    slug: "navigation",
    title: "页面导航",
    summary: "布局模板、页内目录、侧边栏与面包屑、分页、标签归档、反向链接与多语言。",
  ),
  (slug: "typst", title: "Typst 排版", summary: "文档查询、公式与图表、脚注与参考文献、导出 PDF、代码高亮。"),
  (slug: "frontend", title: "前端资源", summary: "静态资源、样式与图标、全站搜索、暗色主题、前端脚本。"),
  (slug: "publishing", title: "数据发布", summary: "外部数据、SEO 与订阅源、404 与重定向、自定义校验、部署。"),
)

#let _icons = (
  "/docs/guides/navigation/layouts/": "layout-template",
  "/docs/guides/navigation/toc/": "list-tree",
  "/docs/guides/navigation/breadcrumbs/": "folder-tree",
  "/docs/guides/navigation/neighbors-and-pagination/": "arrow-left-right",
  "/docs/guides/navigation/taxonomies/": "tags",
  "/docs/guides/navigation/backlinks/": "network",
  "/docs/guides/navigation/i18n/": "languages",
  "/docs/guides/typst/query/": "search-code",
  "/docs/guides/typst/math-and-diagrams/": "sigma",
  "/docs/guides/typst/footnotes-and-citations/": "book-open",
  "/docs/guides/typst/dual-output/": "file-output",
  "/docs/guides/typst/code-blocks/": "code",
  "/docs/guides/frontend/assets-and-images/": "images",
  "/docs/guides/frontend/styles-and-icons/": "palette",
  "/docs/guides/frontend/search/": "search",
  "/docs/guides/frontend/dark-mode/": "sun-moon",
  "/docs/guides/frontend/scripts/": "file-code",
  "/docs/guides/publishing/external-data/": "database",
  "/docs/guides/publishing/seo-and-feeds/": "rss",
  "/docs/guides/publishing/deploy/": "rocket",
  "/docs/guides/publishing/errors-and-redirects/": "signpost",
  "/docs/guides/publishing/diagnostics/": "shield-check",
)

#context {
  let page = current-page()
  let group = sections(page.locale.tag, omit: page.key).find(s => s.pages.first().key.starts-with(page.key))
  if group != none {
    for sub in _subgroups [
      #let prefix = page.key + sub.slug + "/"
      #let items = group.pages.filter(p => p.key.starts-with(prefix))
      #if items.len() > 0 [
        #heading(level: 1, sub.title)#label(sub.slug)

        #sub.summary

        #doc-cards(items.map(target => (
          icon: _icons.at(target.key, default: "file-text"),
          title: target.meta.title,
          body: target.meta.description,
          href: target.key,
        )))
      ]
    ]
  }
}
