#import "@tola/site:0.0.0": project-path

#let reference-by-locale = json(project-path("generated/reference.json")).locales

#let clean-anchor(name) = name.replace(".", "-")

#let plain-summary(src) = {
  if src == none { return "" }
  src.replace(regex(`#ref\("([^"]+)"\)`.text), m => m.captures.first()).replace("`", "").replace("*", "").trim()
}

#let page-key(group, id) = {
  if group == "config" { "config/" + id.replace(".", "/") } else { group + "/" + id }
}

#let find-entry(locale, group, id) = {
  let list = reference-by-locale.at(locale).at(group)
  let field = if group == "config" { "section" } else { "name" }
  list.find(item => item.at(field) == id)
}

#let _index-copy = (
  en: (
    config: (
      title: "Configuration",
      description: "All tola.toml tables, keys, defaults, and examples.",
    ),
    packages: (
      title: "Built-in packages",
      description: "Signatures, parameters, and examples for the @tola/* Typst packages.",
    ),
    scripts: (
      title: "Built-in scripts",
      description: "Commands and options for the @tola-scripts/* Nushell tools.",
    ),
  ),
  "zh-Hans": (
    config: (
      title: "配置项",
      description: "tola.toml 的全部配置表、字段、默认值与示例。",
    ),
    packages: (
      title: "内置包",
      description: "@tola/* 内置 Typst 包的签名、参数与用法示例。",
    ),
    scripts: (
      title: "内置脚本",
      description: "@tola-scripts/* 内置 Nushell 脚本的命令与选项。",
    ),
  ),
)

#let reference-index-meta(locale, group, order: 0) = {
  let info = _index-copy.at(locale).at(group)
  (title: info.title, description: info.description, order: order)
}

#let _config-previews(entry) = {
  let previews = (:)
  for key in entry.at("keys", default: ()) {
    previews.insert(clean-anchor(key.name), (
      title: key.path,
      description: plain-summary(key.at("body", default: "")),
      signature: "",
      same-page: true,
    ))
  }
  previews
}

#let _package-previews(entry) = {
  let previews = (:)
  for member in entry.at("exports", default: ()) {
    let is-fn = member.at("kind", default: "") == "function"
    previews.insert(clean-anchor(member.name), (
      title: member.name,
      description: plain-summary(member.at("summary", default: "")),
      signature: if is-fn { member.declaration } else { "" },
      same-page: true,
    ))
    for method in member.at("methods", default: ()) {
      let anchor = clean-anchor(member.name + "-" + method.name)
      previews.insert(anchor, (
        title: member.name + "." + method.name,
        description: plain-summary(method.at("summary", default: "")),
        signature: method.declaration,
        same-page: true,
      ))
    }
  }
  previews
}

#let _script-previews(entry) = {
  let previews = (:)
  for cmd in entry.at("commands", default: ()) {
    let label-title = entry.locator + if cmd.name == "main" { "" } else { " " + cmd.name }
    previews.insert(clean-anchor(cmd.name), (
      title: label-title,
      description: plain-summary(cmd.at("summary", default: "")),
      signature: cmd.usage,
      same-page: true,
    ))
  }
  previews
}

#let reference-meta(locale, group, id, order: 0) = {
  let entry = find-entry(locale, group, id)
  let description = plain-summary(entry.at("summary", default: ""))

  if group == "config" {
    (title: entry.header, description: description, order: order, link-previews: _config-previews(entry))
  } else if group == "packages" {
    (title: entry.title, description: description, order: order, link-previews: _package-previews(entry))
  } else {
    (title: entry.locator, description: description, order: order, link-previews: _script-previews(entry))
  }
}
