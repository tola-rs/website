#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "Guides",
  description: "Focused recipes for navigation, Typst authoring and queries, assets and styles, external data, feeds, and deployment.",
  order: 0,
))

#title()

Task-focused guides for building sites with Tola, organized by topic.

#let _subgroups = (
  (
    slug: "navigation",
    title: "Navigation",
    summary: "Layouts, table of contents, sidebar trees and breadcrumbs, pagination, taxonomies, backlinks, and i18n.",
  ),
  (
    slug: "typst",
    title: "Typst",
    summary: "Document queries, math and diagrams, footnotes and citations, PDF output, and code blocks.",
  ),
  (
    slug: "frontend",
    title: "Frontend",
    summary: "Static assets and images, CSS and icons, site search, dark mode, and client scripts.",
  ),
  (
    slug: "publishing",
    title: "Publishing",
    summary: "External data and assets, SEO and feeds, 404s and redirects, custom diagnostics, and deploy.",
  ),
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
