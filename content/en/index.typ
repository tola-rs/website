#import "@tola/source:0.0.0": tola-meta
#import "@tola/module:0.0.0": get-module
#import "@tola/site:0.0.0": site
#import "@tola-modules/docs:0.0.0": home-capabilities, home-features, home-hero, logo-url

#let (repository, versions) = get-module("docs").options
#let license = site.options.license
#let title = "Your whole site is one Typst program"

#tola-meta((
  title: title,
  layout: "landing",
  description: "A static site generator built on Typst. Organize pages, templates, assets, and publishing in one language.",
))

#home-hero(
  [Your whole site is \ #html.span(class: "home-title-accent")[one Typst program]],
  "A static site generator built on Typst",
  (href: "/docs/", label: "Read the docs"),
  (href: repository, label: "View on GitHub"),
  [v#versions.tola · #license.name licensed · #link("/docs/start/installation/")[Other install methods]],
  logo-url(),
  command: (
    unix: "curl -fsSL https://tola.build/install.sh | sh",
    windows: "irm https://tola.build/install.ps1 | iex",
  ),
)

#home-capabilities("Typst capabilities", (
  (
    icon: "file-pen-line",
    title: "Content and templates",
    body: [Content, templates, and components share one language, reusing structure with functions, data, and style rules.],
  ),
  (
    icon: "square-function",
    title: "Math and diagrams",
    body: [Write math equations directly in your prose and create charts or diagrams with Typst drawing packages.],
  ),
  (
    icon: "file-output",
    title: "One source, many outputs",
    body: [Publish HTML and downloadable PDFs from one source file, or arrange it across multiple pages.],
  ),
  (
    icon: "blocks",
    title: "Single binary & packages",
    body: [One self-contained binary works out of the box and reuses Typst community packages directly.],
  ),
))

#home-features(
  "Extensions for static sites",
  (
    (
      icon: "package",
      title: "Modules and themes",
      body: [Drop in community themes and components, or package and share your own modules with others.],
      link: "Modules",
      href: "/docs/extend/modules/",
    ),
    (
      icon: "plug",
      title: "Build hooks",
      body: [Run custom scripts and external tools before compilation, during output assembly, or after publish.],
      link: "Hooks",
      href: "/docs/extend/hooks/",
    ),
    (
      icon: "notebook-tabs",
      title: "Content and navigation",
      body: [Write templates and components for sidebar trees, breadcrumbs, tables of contents, pagination, and backlinks.],
      link: "Layouts",
      href: "/docs/guides/navigation/layouts/",
    ),
    (
      icon: "images",
      title: "Images, icons, and code",
      body: [Resize and convert images at build time, highlight code in light and dark themes, and customize vector icon sets.],
      link: "Static assets",
      href: "/docs/guides/frontend/assets-and-images/",
    ),
    (
      icon: "list-checks",
      title: "Metadata and checks",
      body: [Validate page metadata, internal links, assets, and anchors, with support for custom check rules.],
      link: "Diagnostics",
      href: "/docs/guides/publishing/diagnostics/",
    ),
    (
      icon: "square-code",
      title: "Preview and editor support",
      body: [Rebuild and hot-reload on save, with completion, hover docs, go-to-definition, and live diagnostics.],
      link: "CLI",
      href: "/docs/start/workflow/",
    ),
    (
      icon: "rss",
      title: "Sharing and feeds",
      body: [Generate social cards, RSS and Atom feeds, sitemaps, custom 404 pages, and URL redirects.],
      link: "SEO & feeds",
      href: "/docs/guides/publishing/seo-and-feeds/",
    ),
    (
      icon: "lock",
      title: "Offline & reproducible builds",
      body: [Lock and vendor remote themes, packages, and icon sets for offline and pure builds.],
      link: "Deploy",
      href: "/docs/guides/publishing/deploy/",
    ),
  ),
  (),
)
