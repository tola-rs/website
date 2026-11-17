#import "../icon.typ": ui-icon

/// Grid of linked cards for documentation hubs and reading paths.
/// Each item has `title`, `body`, `href`, and optional `step` and `icon`.
#let doc-cards(items) = html.div(class: "doc-cards")[
  #for item in items [
    #let step = item.at("step", default: none)
    #let name = item.at("icon", default: none)
    #link(item.href)[
      #html.span(class: "doc-card")[
        #html.span(class: "doc-card-head")[
          #if step != none { html.span(class: "doc-card-step", step) }
          #if name != none { ui-icon(name, class: "doc-card-icon") }
          #html.strong(class: "doc-card-title", item.title)
          #ui-icon("arrow-right", class: "doc-card-arrow")
        ]
        #html.span(class: "doc-card-body", item.body)
      ]
    ]
  ]
]
