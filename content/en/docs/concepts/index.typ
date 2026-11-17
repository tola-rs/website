#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": current-page, doc-cards, sections

#tola-meta((
  title: "Concepts",
  description: "Tola's build pipeline, Typst web authoring, route mapping, and metadata validation.",
  order: 0,
))

#title()

How Tola builds sites, how Typst maps to HTML, how source paths resolve to browser URLs, and how page metadata is validated.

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
