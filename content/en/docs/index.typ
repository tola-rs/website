#import "@tola/source:0.0.0": tola-meta
#import "@tola/address:0.0.0": output-url
#import "@tola-modules/docs:0.0.0": callout, current-page, doc-cards, sections

#tola-meta((
  title: "Documentation",
  description: "Documentation for building, customizing, and deploying static sites with Tola.",
  order: 0,
))

#title()

#callout(kind: "warning", title: "Work in progress")[
  This documentation is still being written and may change substantially.
]

This section covers everything needed to build, customize, and deploy static sites with Tola. If you are new, start with #link("/docs/start/overview/")[Overview] and #link("/docs/start/quick-start/")[Quick start]. To look up configuration fields or package signatures directly, go to #link("/docs/reference/")[Reference].

#doc-cards((
  (
    step: "01",
    title: "Start",
    body: [Install the binary, initialize your first site, and learn daily CLI and editor workflows.],
    href: "/docs/start/overview/",
  ),
  (
    step: "02",
    title: "Concepts",
    body: [Build pipeline, Typst web authoring, route mapping, and metadata schemas.],
    href: "/docs/concepts/",
  ),
  (
    step: "03",
    title: "Guides",
    body: [Navigation, Typst authoring and queries, assets and styles, data, feeds, and deploy.],
    href: "/docs/guides/",
  ),
  (
    step: "04",
    title: "Extend",
    body: [Modules and themes, authoring extensions, multi-stage hooks, Nushell, and build performance.],
    href: "/docs/extend/",
  ),
  (
    step: "05",
    title: "Reference",
    body: [`tola.toml` tables, `@tola/*` package signatures, and `@tola-scripts/*` options.],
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
      - #link(output-url(target.output))[#target.meta.title]: #target.meta.description
    ]
  ]
}
