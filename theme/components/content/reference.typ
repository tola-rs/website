#import "@tola/address:0.0.0": output-of, output-url
#import "../../site/render-data.typ": current-page
#import "reference-data.typ": clean-anchor, find-entry, page-key, reference-by-locale

#let _labels = (
  en: (
    import-heading: [Import],
    subtables: [Subtables],
    keys: [Keys],
    exports: [Exports],
    examples: [Examples],
    related: [Related],
    default: [default],
    values: [values],
    required: [required],
    positional: [Positional parameters],
    rest: [Rest parameters],
    named: [Named parameters],
    option: [Options],
    section: [Section],
    package: [Package],
    script: [Script],
    summary: [Summary],
    commands: [Commands],
  ),
  "zh-Hans": (
    import-heading: [导入],
    subtables: [子配置表],
    keys: [配置键],
    exports: [导出成员],
    examples: [示例],
    related: [相关条目],
    default: [默认值],
    values: [可选值],
    required: [必填],
    positional: [位置参数],
    rest: [可变参数],
    named: [命名参数],
    option: [选项],
    section: [配置表],
    package: [内置包],
    script: [内置脚本],
    summary: [说明],
    commands: [子命令],
  ),
)

#let _route-for(target-page, anchor, ctx) = {
  if anchor != none and target-page == ctx.page {
    return "#" + clean-anchor(anchor)
  }
  let route = output-url(output-of(ctx.prefix + "/docs/reference/" + target-page + "/"))
  if anchor == none { route } else { route + "#" + clean-anchor(anchor) }
}

#let _ref-link(target, ctx) = {
  let (dest-page, anchor) = if target.starts-with("@tola-scripts/") {
    let parts = target.slice("@tola-scripts/".len()).split("#")
    ("scripts/" + parts.first(), parts.at(1, default: none))
  } else if target.starts-with("@tola/") {
    let parts = target.slice("@tola/".len()).split("#")
    ("packages/" + parts.first(), parts.at(1, default: none))
  } else {
    let section = target.trim("[").trim("]")
    ("config/" + section.replace(".", "/"), none)
  }
  link(_route-for(dest-page, anchor, ctx), raw(target))
}

#let _markup(src, ctx, heading-offset: 0) = {
  if src == none or src.trim() == "" { return none }
  let scope = (ref: target => _ref-link(target, ctx))
  if heading-offset > 0 {
    set heading(offset: heading-offset)
    eval(src, mode: "markup", scope: scope)
  } else {
    eval(src, mode: "markup", scope: scope)
  }
}

#let _heading(anchor, body, level: 1) = [
  #heading(level: level, body)#label(clean-anchor(anchor))
]

#let _toml-value(val) = {
  let kind = type(val)
  if kind == str { "\"" + val + "\"" } else if kind == bool { if val { "true" } else { "false" } } else if (
    kind == int or kind == float
  ) { str(val) } else if kind == array { "[" + val.map(_toml-value).join(", ") + "]" } else if kind == dictionary {
    if val.len() == 0 { "{}" } else { "{ " + val.pairs().map(((k, v)) => k + " = " + _toml-value(v)).join(", ") + " }" }
  } else { repr(val) }
}

#let _examples(items, ctx, heading-offset: 0) = {
  if items.len() == 0 { return none }
  let labels = _labels.at(ctx.locale)
  if heading-offset == 0 {
    _heading("examples", labels.examples)
  }
  for ex in items {
    if ex.at("title", default: "") != "" {
      html.p(class: "ref-example-title", strong(ex.title))
    }
    let desc = ex.at("description", default: none)
    if desc != none { _markup(desc, ctx, heading-offset: heading-offset) }
    raw(ex.code.trim("\n", at: end), lang: ex.at("lang", default: none), block: true)
  }
}

#let _related-link(item, ctx) = {
  let kind = item.kind
  if kind == "config" {
    let dest = page-key("config", item.section)
    link(_route-for(dest, none, ctx), raw(item.header))
  } else if kind == "package" {
    let dest = page-key("packages", item.name)
    link(_route-for(dest, none, ctx), raw(item.title))
  } else if kind == "export" {
    let dest = page-key("packages", item.package)
    let text = "@" + "tola/" + item.package + "#" + item.name
    link(_route-for(dest, item.name, ctx), raw(text))
  } else if kind == "script" {
    let dest = page-key("scripts", item.name)
    link(_route-for(dest, none, ctx), raw(item.locator))
  } else if kind == "command" {
    let dest = page-key("scripts", item.script)
    let text = "@" + "tola-scripts/" + item.script + "#" + item.name
    link(_route-for(dest, item.name, ctx), raw(text))
  }
}

#let _related(items, ctx) = {
  if items.len() == 0 { return none }
  let labels = _labels.at(ctx.locale)
  let sep = if ctx.locale == "en" { [: ] } else { [：] }
  html.p(class: "ref-related")[
    #strong(labels.related)#sep#items.map(it => _related-link(it, ctx)).join([, ])
  ]
}

#let _badge(text, class: "ref-badge") = html.span(class: class, text)

#let _parameters(params, ctx) = {
  let labels = _labels.at(ctx.locale)
  let sep = if ctx.locale == "en" { [: ] } else { [：] }
  for kind in ("positional", "rest", "named", "option") {
    let group = params.filter(p => p.kind == kind)
    if group.len() == 0 { continue }
    html.p(class: "ref-group-label", strong(labels.at(kind)))
    html.ul(
      class: "reference-parameters",
      group
        .map(param => {
          let name = raw(if param.kind == "rest" { ".." + param.name } else { param.name })
          let meta = ()
          if param.at("short", default: none) != none {
            name += [, ] + raw("-" + param.short)
          }
          if param.at("type", default: none) != none {
            meta.push(_badge(raw(param.type)))
          }
          if param.at("required", default: false) {
            meta.push(_badge(labels.required, class: "ref-badge ref-badge-required"))
          }
          if param.at("default", default: none) != none {
            meta.push(_badge([#labels.default: #raw(param.default)]))
          }
          let head = name
          if meta.len() > 0 { head += [ ] + meta.join([ ]) }
          let desc = param.at("description", default: none)
          if desc != none and desc.trim() != "" {
            head += sep + _markup(desc, ctx)
          }
          html.li(head)
        })
        .join(),
    )
  }
}

#let _render-config(entry, ctx) = {
  let labels = _labels.at(ctx.locale)
  let summary = entry.at("summary", default: none)
  if summary != none { par(_markup(summary, ctx)) }
  _markup(entry.at("body", default: none), ctx)

  let children = entry.at("children", default: ())
  if children.len() > 0 {
    _heading("subtables", labels.subtables)
    table(
      columns: (auto, 1fr),
      table.header(labels.section, labels.summary),
      ..children
        .map(ch => (
          link(_route-for(page-key("config", ch.section), none, ctx), raw(ch.header)),
          _markup(ch.at("summary", default: ""), ctx),
        ))
        .flatten(),
    )
  }

  let keys = entry.at("keys", default: ())
  if keys.len() > 0 {
    _heading("keys", labels.keys)
    for key in keys {
      _heading(key.name, raw(key.name), level: 2)
      let badges = ()
      if "default" in key {
        badges.push(_badge([#labels.default: #raw(_toml-value(key.default))]))
      }
      let values = key.at("values", default: ())
      if values.len() > 0 {
        badges.push(_badge([#labels.values: #values.map(raw).join([ | ])]))
      }
      if badges.len() > 0 {
        html.p(class: "ref-meta-line", badges.join([ ]))
      }
      _markup(key.at("body", default: none), ctx, heading-offset: 2)
    }
  }

  _examples(entry.at("examples", default: ()), ctx)
  _related(entry.at("related", default: ()), ctx)
}

#let _render-package(entry, ctx) = {
  let labels = _labels.at(ctx.locale)
  let summary = entry.at("summary", default: none)
  if summary != none { par(_markup(summary, ctx)) }

  _heading("import", labels.import-heading)
  raw(entry.import, lang: "typst", block: true)

  _markup(entry.at("body", default: none), ctx)
  _examples(entry.at("examples", default: ()), ctx)

  let exports = entry.at("exports", default: ())
  if exports.len() > 0 {
    _heading("exports", labels.exports)
    html.ul(
      class: "reference-exports",
      exports
        .map(member => {
          html.li(link("#" + clean-anchor(member.name), raw(member.name)))
        })
        .join(),
    )
  }

  _related(entry.at("related", default: ()), ctx)

  for member in exports {
    _heading(member.name, raw(member.name))
    raw(member.declaration, lang: "typc", block: true)
    let m-summary = member.at("summary", default: none)
    if m-summary != none { par(_markup(m-summary, ctx)) }
    _markup(member.at("body", default: none), ctx, heading-offset: 1)
    _parameters(member.at("parameters", default: ()), ctx)

    for method in member.at("methods", default: ()) {
      let anchor = member.name + "-" + method.name
      _heading(anchor, raw(method.name), level: 2)
      let note = method.at("receiver_note", default: none)
      if note != none { html.p(class: "muted", _markup(note, ctx)) }
      raw(method.declaration, lang: "typc", block: true)
      let ms = method.at("summary", default: none)
      if ms != none { par(_markup(ms, ctx)) }
      _markup(method.at("body", default: none), ctx, heading-offset: 2)
      _parameters(method.at("parameters", default: ()), ctx)
    }

    _examples(member.at("examples", default: ()), ctx, heading-offset: 1)
    _related(member.at("related", default: ()), ctx)
  }
}

#let _render-script(entry, ctx) = {
  let summary = entry.at("summary", default: none)
  if summary != none { par(_markup(summary, ctx)) }
  _markup(entry.at("body", default: none), ctx)

  for cmd in entry.at("commands", default: ()) {
    _heading(cmd.name, raw(cmd.name))
    raw(cmd.usage, lang: "sh", block: true)
    let cs = cmd.at("summary", default: none)
    if cs != none { par(_markup(cs, ctx)) }
    _markup(cmd.at("body", default: none), ctx, heading-offset: 1)
    _parameters(cmd.at("parameters", default: ()) + cmd.at("options", default: ()), ctx)
    _examples(cmd.at("examples", default: ()), ctx, heading-offset: 1)
  }
}

#let _context(locale, page) = (
  locale: locale,
  page: page,
  prefix: current-page().locale.route.trim("/", at: end),
)

/// Render one reference entry from generated/reference.json.
#let reference-entry(locale, group, id) = context {
  let entry = find-entry(locale, group, id)
  let ctx = _context(locale, page-key(group, id))
  if group == "config" {
    _render-config(entry, ctx)
  } else if group == "packages" {
    _render-package(entry, ctx)
  } else if group == "scripts" {
    _render-script(entry, ctx)
  }
}

/// Render a reference group index table (config, packages, or scripts).
#let reference-index(locale, group) = context {
  let help = reference-by-locale.at(locale)
  let labels = _labels.at(locale)
  let ctx = _context(locale, group)

  if group == "config" {
    let intro = if locale == "en" {
      [Every configuration table accepted by `tola.toml`. In the terminal, run `tola help "[build]"` to read any section offline.]
    } else {
      [`tola.toml` 支持的全部配置表。在终端中运行 `tola help --lang zh "[build]"` 即可离线查阅任意一节。]
    }
    par(intro)
    table(
      columns: (auto, 1fr),
      table.header(labels.section, labels.summary),
      ..help
        .config
        .map(item => (
          link(_route-for(page-key("config", item.section), none, ctx), raw(item.header)),
          _markup(item.at("summary", default: ""), ctx),
        ))
        .flatten(),
    )
  } else if group == "packages" {
    let intro = if locale == "en" {
      [Import Tola's built-in Typst packages at version `0.0.0`, for example `#import "@tola/address:0.0.0": output-url`. In the terminal, run `tola help "@tola/address" output-url`.]
    } else {
      [内置 Typst 包的版本号统一为 `0.0.0`，例如 `#import "@tola/address:0.0.0": output-url`。在终端中可运行 `tola help --lang zh "@tola/address" output-url` 查阅单个导出。]
    }
    par(intro)
    table(
      columns: (auto, 1fr),
      table.header(labels.package, labels.summary),
      ..help
        .packages
        .map(item => (
          link(_route-for(page-key("packages", item.name), none, ctx), raw(item.title)),
          _markup(item.at("summary", default: ""), ctx),
        ))
        .flatten(),
    )
  } else if group == "scripts" {
    let intro = if locale == "en" {
      [Run built-in scripts with `tola nu @tola-scripts/<name>`. See #link("/docs/extend/nushell/")[Nushell scripts] to write your own.]
    } else {
      [使用 `tola nu @tola-scripts/<name>` 运行内置脚本。编写自定义脚本与构建钩子请参阅 #link("/docs/extend/nushell/")[Nushell 脚本]。]
    }
    par(intro)
    table(
      columns: (auto, auto, 1fr),
      table.header(labels.script, labels.commands, labels.summary),
      ..help
        .scripts
        .map(item => {
          let cmds = item.at("commands", default: ()).map(c => raw(c.name)).join([, ])
          (
            link(_route-for(page-key("scripts", item.name), none, ctx), raw(item.locator)),
            cmds,
            _markup(item.at("summary", default: ""), ctx),
          )
        })
        .flatten(),
    )
  }
}
