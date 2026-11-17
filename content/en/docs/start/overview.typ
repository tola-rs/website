#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, doc-cards

#tola-meta((
  title: "Overview",
  description: "How Tola builds a static site from a single Typst entry program and how the build workflow fits together.",
  order: 0,
))

#title()

Tola is a static site generator built on #link("https://typst.app/")[Typst]. One Typst entry program (defaulting to `site.typ`) controls the entire site: source discovery, metadata validation, route mapping, templates, and data aggregation all live in the same language.

= Site entry <site-entry>

In Tola, the entry program compiles as a single Typst Bundle and decides which output files are produced. This `site.typ` declares a home page and an about page directly:

```typst
#let shell(body) = html.main(class: "page", body)

#document("index.html", format: "html", title: "Home")[
  #shell[
    #title[Hello, Tola]

    See #link("/about/")[About].
  ]
]

#document("about/index.html", format: "html", title: "About")[
  #shell[
    #title[About]

    $ integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2 $
  ]
]
```

Running `tola build` writes `index.html` and `about/index.html` into the publish directory (defaulting to `public/`), serving routes `/` and `/about/`.

As a site grows, move page content into `content/`, scan it with `all-sources()` in `site.typ`, and `#include` each source into a template. Because the entire site compiles in one context, tables of contents, cross-document links, backlinks, and link checking work natively without regex post-processing or external plugins.

= Workflow <architecture>

```mermaid
flowchart LR
  accTitle: Tola site workflow
  accDescr: Author config, content, and templates, preview with dev, verify with check, and emit HTML, PDFs, feeds, and assets with build.
  subgraph write["Source files"]
    direction TB
    cfg["tola.toml + modules"]
    src["content/*.typ\nContent & metadata"]
    tpl["site.typ / theme\nTemplates & assets"]
  end
  subgraph cli["Commands"]
    direction TB
    dev["tola dev\nLive reload"]
    chk["tola check\nLinks · anchors · conflicts"]
    bld["tola build\nFull output"]
  end
  subgraph out["Publish directory (public/)"]
    direction TB
    html["HTML pages & PDFs"]
    feed["RSS / Atom / Sitemap"]
    res["Images · icons · CSS · search"]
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

- Semantic HTML and native math: `= Headings`, `#link(...)`, lists, and tables export to standard HTML elements; inline and display equations export to native MathML with no client-side JavaScript:

  $ integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2 $

- Whole-site verification: Before writing `public/`, Tola merges Bundle outputs, static assets, and hook outputs, then checks path uniqueness, internal links, asset references, and page fragments.
- Bundled toolchain: One binary ships pinned versions of Typst and Nushell, so helper scripts, image resizing, and diagnostics behave identically on macOS, Linux, and Windows.
- Modular extensions: Directories containing `tola-module.toml` can package component libraries, themes, named queries, CLI subcommands, and initializers; `tailwind` and `resize-images` are built in.

#callout(title: "About Typst versions")[
  Typst's HTML and Bundle export is still evolving. Each Tola release pins a matching Typst and Nushell version; run `tola --version` to inspect your local build.
]

= Reading order <reading-order>

#doc-cards((
  (
    step: "01",
    title: "Install & quick start",
    body: [Install the binary, initialize your first site, and learn daily CLI commands.],
    href: "/docs/start/installation/",
  ),
  (
    step: "02",
    title: "Concepts",
    body: [Understand the build pipeline, Typst syntax, route mapping, and metadata validation.],
    href: "/docs/concepts/",
  ),
  (
    step: "03",
    title: "Guides",
    body: [Look up navigation, math and diagrams, assets, search, feeds, and deployment.],
    href: "/docs/guides/",
  ),
  (
    step: "04",
    title: "Extend & reference",
    body: [Write modules and hooks, or browse all config tables and built-in packages.],
    href: "/docs/reference/",
  ),
))
