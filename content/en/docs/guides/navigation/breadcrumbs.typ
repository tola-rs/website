#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "Trees & breadcrumbs",
  description: "Build a multi-level doc tree from path segments, support virtual parent directories, validate sibling order, and render sidebars and breadcrumbs.",
  order: 120,
))

#title()

Documentation sites often nest two or three directories deep without adding a separate `index.typ` for every intermediate folder (such as `content/docs/guides/navigation/`). Building one tree from `route-segments` lets your sidebar, breadcrumbs, and reading order share the same source of truth.

= Tree queries <collection-tree>

When every intermediate folder has a real page, assign `key` and `parent` fields and query directly with `@tola/collection:0.0.0`:

```typst
#import "@tola/address:0.0.0": join-route, output-url
#import "@tola/collection:0.0.0": children, lineage

// Derive key and parent key for each page
#let attach-parent(page) = {
  let parent = if page.segments.len() <= 1 {
    none
  } else {
    join-route(page.segments.slice(0, -1))
  }
  (..page, parent: parent)
}

#let tree-pages = docs.map(attach-parent)

// Breadcrumb trail from root to current page
#let crumbs = lineage(
  tree-pages,
  page.key,
  key: item => item.key,
  parent: item => item.parent,
)

#html.nav(aria-label: "Breadcrumbs")[
  #crumbs.map(item => link(output-url(item.output), item.meta.title)).join([ / ])
]
```

`@tola/collection` provides:

- `children(members, of, parent:, key:)`: direct children.
- `descendants(members, of, parent:, key:)`: pre-order descendants.
- `ancestors(members, at, parent:, key:)`: root down to direct parent (excluding self).
- `lineage(members, at, parent:, key:)`: root down to self, suited for breadcrumbs.
- `siblings(members, at, parent:, key:)`: other items sharing the same parent.

= Virtual groups <virtual-folders>

If a directory contains child pages without an `index.typ`, `lineage` stops at the missing parent. Synthesize virtual nodes (`page: none`) for every prefix path first, then group by `parent`:

```typst
#import "@tola/address:0.0.0": join-route
#import "@tola/collection:0.0.0": group-by, index-by

#let group-titles = (
  "/docs/start/": "Start",
  "/docs/guides/": "Guides",
  "/docs/guides/navigation/": "Navigation",
)

#let build-doc-nodes(docs) = {
  let by-key = index-by(docs, key: p => p.key)
  let nodes = (:)

  for page in docs {
    for depth in range(1, page.segments.len() + 1) {
      let segs = page.segments.slice(0, depth)
      let key = join-route(segs)
      if key in nodes { continue }
      let target = by-key.at(key, default: none)
      let title = if target != none {
        target.meta.title
      } else {
        group-titles.at(key, default: segs.last())
      }
      let parent = if depth == 1 { none } else { join-route(segs.slice(0, -1)) }
      nodes.insert(key, (key: key, page: target, title: title, parent: parent))
    }
  }
  nodes.values()
}
```

Since virtual folders have no `order` field of their own, sort them by the minimum `order` among their descendant pages:

```typst
#let build-tree(docs, root: "/docs/") = {
  let nodes = build-doc-nodes(docs)
  let by-key = index-by(nodes, key: n => n.key)
  let by-parent = group-by(nodes.filter(n => n.parent != none), key: n => n.parent)

  let min-order(prefix) = {
    let orders = docs
      .filter(p => p.key.starts-with(prefix) and p.meta.order != none)
      .map(p => p.meta.order)
    if orders.len() == 0 { 999999 } else { calc.min(..orders) }
  }

  let children-map = (:)
  for key in by-key.keys() {
    let kids = by-parent.at(key, default: ()).sorted(key: n => {
      let ord = if n.page != none { n.page.meta.order } else { min-order(n.key) }
      (ord, n.key)
    })
    children-map.insert(key, kids)
  }
  (root: root, nodes: by-key, children: children-map)
}
```

= Collapsible sidebar <collapsible-sidebar>

Render arbitrary nesting using native `<details>` and `<summary>` without JavaScript: open top-level sections by default, and open nested groups whenever they contain `current-key`:

```typst
#import "@tola/address:0.0.0": output-url

#let render-sidebar(tree, current-key) = {
  let render-node(node, top-level: false) = {
    let kids = tree.children.at(node.key, default: ())
    if kids.len() == 0 {
      if node.page == none { return none }
      let attrs = (href: output-url(node.page.output))
      if node.key == current-key { attrs.insert("aria-current", "page") }
      return html.li(html.a(..attrs, node.title))
    }

    let contains-current = current-key != none and (
      current-key == node.key or current-key.starts-with(node.key)
    )
    let details-attrs = (class: "nav-group")
    if top-level or contains-current { details-attrs.insert("open", "") }

    html.li[
      #html.elem("details", attrs: details-attrs)[
        #html.summary(node.title)
        #html.ul[
          #if node.page != none {
            let attrs = (href: output-url(node.page.output))
            if node.key == current-key { attrs.insert("aria-current", "page") }
            html.li(html.a(..attrs, "Overview"))
          }
          #for child in kids { render-node(child) }
        ]
      ]
    ]
  }

  let top-groups = tree.children.at(tree.root, default: ())
  html.aside(class: "sidebar")[
    #html.nav(aria-label: "Documentation navigation")[
      #html.ul[
        #for group in top-groups { render-node(group, top-level: true) }
      ]
    ]
  ]
}
```

= Breadcrumbs <breadcrumbs-virtual>

Walk `node.parent` up to the root: render real pages as links, virtual folders (`node.page == none`) as `<span>`, and the current page with `aria-current="page"`:

```typst
#let trail(tree, key) = {
  let node = tree.nodes.at(key, default: none)
  if node == none { return () }
  let chain = (node,)
  while node.parent != none {
    node = tree.nodes.at(node.parent)
    chain.push(node)
  }
  chain.rev()
}

#let render-breadcrumbs(tree, current-key) = {
  let chain = trail(tree, current-key)
  if chain.len() <= 1 { return }

  html.nav(aria-label: "Breadcrumbs", class: "breadcrumbs")[
    #html.ol[
      #for item in chain {
        html.li({
          if item.key == current-key {
            html.span(aria-current: "page", item.title)
          } else if item.page != none {
            html.a(href: output-url(item.page.output), item.title)
          } else {
            html.span(item.title)
          }
        })
      }
    ]
  ]
}
```

= Sibling order checks <validate-sibling-orders>

Duplicate `order` numbers in the same folder are easy to introduce when collaborating. Build a custom `@tola/schema` validator with `check` and `issue` over `tree.children` and run it via `parse-sources` so duplicates pinpoint the conflicting files:

```typst
#import "@tola/collection:0.0.0": group-by
#import "@tola/schema:0.0.0" as s
#import "@tola/source:0.0.0": parse-sources

#let check-sibling-orders(tree, docs) = {
  let conflicts = (:)
  for (parent, kids) in tree.children {
    let ordered = kids.filter(n => n.page != none and n.page.meta.order != none)
    for (ord, dupes) in group-by(ordered, key: n => str(n.page.meta.order)) {
      if dupes.len() < 2 { continue }
      let first = dupes.first().page
      let notes = dupes.slice(1).map(n => "also used by " + n.page.path)
      conflicts.insert(first.path, (
        s.issue("Duplicate order " + ord + " in " + parent, path: ("order",), notes: notes),
      ))
    }
  }
  let _ = parse-sources(docs, doc => s.check(dictionary, _ => conflicts.at(doc.path, default: ())))
}
```

#callout(title: "In this repository")[
  `theme/site/tree.typ`, `theme/site/docs.typ`, and `theme/schemas/docs.typ` implement this pattern and also emit depth-first `reading-order` directly from `tree`.
]
