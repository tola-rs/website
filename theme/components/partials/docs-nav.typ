// Documentation sidebar and reading neighbors.

#import "@tola/address:0.0.0": output-url
#import "../icon.typ": ui-icon
#import "../assets.typ": inline-script
#import "../../settings.typ": options

#let _node-link(current-key, node, class: none) = {
  let attrs = (href: output-url(node.page.output))
  if class != none { attrs.insert("class", class) }
  if node.key == current-key { attrs.insert("aria-current", "page") }
  html.a(..attrs, node.title)
}

/// Documentation sidebar with disclosures for groups and links for pages.
#let sidebar(tree, current-key, messages) = {
  let label = messages.navigation
  let root = tree.nodes.at(tree.root, default: none)
  let groups = tree.children.at(tree.root)
  // Recursive branch.
  let branch(node, group: false) = {
    let children = tree.children.at(node.key)
    let default-title = if children.len() == 0 { node.title } else { messages.group-overview }
    let page-node = (..node, title: messages.sidebar-titles.at(node.key, default: default-title))
    if children.len() == 0 {
      let leaf = if node.page != none {
        _node-link(current-key, page-node, class: if group { "nav-group" } else { none })
      } else {
        html.span(class: "nav-group", node.title)
      }
      return html.li(leaf)
    }

    let contains-current = (
      current-key != none
        and (
          current-key == node.key or current-key.starts-with(node.key)
        )
    )
    let details-attrs = (class: "nav-section", "data-navigation-group": node.key)
    if group or contains-current { details-attrs.insert("open", "") }

    html.li[
      #html.elem("details", attrs: details-attrs)[
        #html.summary(class: "nav-group")[
          #node.title
          #ui-icon("chevron-down")
        ]
        #html.ul(class: "nav-children")[
          #if node.page != none { html.li(_node-link(current-key, page-node)) }
          #children.map(branch).join()
        ]
      ]
    ]
  }
  html.elem("aside", attrs: (
    class: "docs-sidebar",
    "data-pagefind-ignore": "",
    "data-navigation-base": output-url("index.html"),
  ))[
    #html.elem("details", attrs: (class: "navigation-panel", "data-navigation-panel": "sidebar"))[
      #html.summary(class: "navigation-toggle")[
        #label
        #ui-icon("chevron-down")
      ]
      #html.nav(aria-label: label)[
        #html.ul[
          #if root != none and root.page != none {
            let root-node = (..root, title: messages.sidebar-titles.at(root.key, default: root.title))
            html.li(_node-link(current-key, root-node, class: "nav-group"))
          }
          #groups.map(branch.with(group: true)).join()
        ]
      ]
    ]
    #if options.typescript { html.script(inline-script("navigation-init")) }
  ]
}

#let _neighbor-link(direction, text, target) = if target == none { none } else {
  let arrow = if direction == "before" { "chevron-left" } else { "chevron-right" }
  html.a(href: output-url(target.output), class: "neighbor " + direction)[
    #ui-icon(arrow)
    #html.span(class: "neighbor-text")[
      #html.span(class: "muted", text)
      #html.strong(target.meta.title)
    ]
  ]
}

/// Previous/next reading links.
#let page-neighbors(neighbors, messages) = {
  if neighbors == none or neighbors.len() == 0 { return }
  html.nav(aria-label: messages.navigation, class: "page-neighbors")[
    #for (direction, text) in (("before", messages.previous), ("after", messages.next)) {
      _neighbor-link(direction, text, neighbors.at(direction, default: none))
    }
  ]
}
