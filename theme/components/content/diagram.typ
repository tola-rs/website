// Mermaid fences publish light and dark SVGs per unique diagram.

#import "@tola/address:0.0.0": output-url
#import "@tola/hash:0.0.0": blake3, bytes-to-hex
#import "@tola/module:0.0.0": get-module
#import "../assets.typ": output-name

#let _font = "system-ui, -apple-system, PingFang SC, Microsoft YaHei, sans-serif"

#let _themes = (
  light: (
    bg: "#f7f8f7",
    surface: "#f1f6f4",
    cluster: "#edf3f0",
    cluster-border: "#c4d4ce",
    border: "#007a63",
    text: "#0f1f1a",
    line: "#5b6b65",
  ),
  dark: (
    bg: "#1b1e1d",
    surface: "#242627",
    cluster: "#202322",
    cluster-border: "#3a3f41",
    border: "#35c3a1",
    text: "#e5e7e9",
    line: "#8f989c",
  ),
)

#let _merman-config(palette) = (
  theme: "base",
  look: "classic",
  flowchart: (
    useMaxWidth: false,
    curve: "basis",
    nodeSpacing: 34,
    rankSpacing: 46,
    padding: 12,
  ),
  themeVariables: (
    background: palette.bg,
    edgeLabelBackground: palette.bg,
    primaryColor: palette.surface,
    primaryBorderColor: palette.border,
    primaryTextColor: palette.text,
    secondaryColor: palette.cluster,
    tertiaryColor: palette.cluster,
    clusterBkg: palette.cluster,
    clusterBorder: palette.cluster-border,
    lineColor: palette.line,
    titleColor: palette.text,
    fontFamily: _font,
    fontSize: "13.5px",
  ),
)

#let _scoped-css(palette) = (
  "text{font-weight:500}"
    + ".edgeLabel rect{opacity:1!important;fill:"
    + palette.bg
    + "!important;rx:4px;ry:4px}"
    + ".edgeLabel span,.edgeLabel p{background:"
    + palette.bg
    + "!important;color:"
    + palette.text
    + "!important}"
)

#let _diagram-id(source) = {
  let key = (source: source, themes: _themes, version: 2)
  bytes-to-hex(blake3(bytes(repr(key)))).slice(0, 8)
}

#let _diagram-alt(source) = {
  let title = ""
  let desc = ""
  for line in source.split("\n") {
    let trimmed = line.trim()
    if trimmed.starts-with("accTitle:") { title = trimmed.slice("accTitle:".len()).trim() }
    if trimmed.starts-with("accDescr:") { desc = trimmed.slice("accDescr:".len()).trim() }
  }
  if title == "" { desc } else if desc == "" { title } else { title + "：" + desc }
}

#let _diagram-label = label(get-module().name + "-diagram")
#let _diagram-output(id, mode) = output-name("diagrams/" + id + "-" + mode + ".svg")

/// Fence handler for `mermaid` blocks.
#let mermaid-block(source) = {
  let alt = _diagram-alt(source.text)
  let id = _diagram-id(source.text)
  html.div(class: "mermaid-diagram")[
    #metadata((id: id, source: source.text)) #_diagram-label
    #html.img(
      class: "diagram-light",
      src: output-url(_diagram-output(id, "light")),
      alt: alt,
      loading: "lazy",
    )
    #html.img(
      class: "diagram-dark",
      src: output-url(_diagram-output(id, "dark")),
      alt: alt,
      loading: "lazy",
    )
  ]
}

/// Publish light and dark SVGs for each recorded diagram at bundle top level.
#let publish-diagrams() = context {
  let seen = (:)
  for item in query(_diagram-label) {
    let v = item.value
    if seen.at(v.id, default: false) { continue }
    seen.insert(v.id, true)
    import "@preview/merman:0.5.0": mermaid-svg
    for (mode, palette) in _themes {
      asset(
        _diagram-output(v.id, mode),
        mermaid-svg(
          v.source,
          site-config: _merman-config(palette),
          scoped-css: _scoped-css(palette),
        ),
      )
    }
  }
}
