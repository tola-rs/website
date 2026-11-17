/// Note block with optional title and kind ("note", "tip", or "warning").
#let callout(body, title: none, kind: "note") = html.aside(class: "callout callout-" + kind)[
  #if title != none { html.p(class: "callout-title", html.strong(title)) }
  #html.div(class: "callout-body", body)
]
