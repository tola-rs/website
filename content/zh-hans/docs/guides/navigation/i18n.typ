#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "多语言",
  description: "按语言组织目录与路由前缀、映射翻译页、实现逻辑链接自动本地化与缺失翻译回退。",
  order: 160,
))

#title()

Tola 在配置层面记录站点的语言列表（`site.language` 与 `site.languages`），不强制特定的目录或 URL 方案。通常按语言分目录存放源文件，把语言前缀和页面逻辑键分开处理。

= 语言配置 <locale-layout>

在 `tola.toml` 中声明站点支持的全部语言标签（遵循 BCP 47，默认语言 `language` 必须出现在 `languages` 中）：

```toml
[site]
title = "我的站点"
origin = "https://example.com"
language = "zh-Hans"
languages = ["zh-Hans", "en"]
```

源文件按语言目录存放，同一页面在不同语言下保持相同的相对路径：

```text
content/
  zh-hans/
    index.typ
    docs/install.typ
  en/
    index.typ
    docs/install.typ
```

入口程序根据首段目录识别语言，并把去掉语言前缀后的路径记为逻辑键 `key`（例如 `/docs/install/`）：

- 默认语言可省略前缀（发布到 `/docs/install/`），或统一保留前缀（`/zh-hans/docs/install/` 与 `/en/docs/install/`）。
- 两种路由策略只影响 `page.output` 的拼接，不影响逻辑键 `page.key`。

= 语言与文案 <locale-text-and-messages>

每个 `site.languages` 元素都是已解析的语言记录，包含 `tag`（如 `"zh-Hans"`）、`lang`（`"zh"`）、`script`（`"Hans"`）和 `region`。渲染每篇文档时，同时设置 Typst 文本语言和 HTML `lang` 属性：

```typst
#set text(
  lang: page.locale.lang,
  script: page.locale.script,
  region: page.locale.region,
)

#document(page.output, format: "html", title: page.meta.title)[
  #html.html(lang: page.locale.tag)[
    ...
  ]
]
```

界面固定文案（如“上一篇”“目录”“搜索”）按语言标签存成独立字典文件（例如 `locales/zh-Hans.typ`、`locales/en.typ`），渲染组件时直接读取 `page.locale.messages`。

= 语言切换 <language-switcher>

用 `@tola/collection` 的 `group-by` 按逻辑键 `page.key` 将同一页面的所有翻译版本聚在一起，同时按 `(locale.tag, page.key)` 建索引。切换语言时，如果目标语言尚未翻译当前页面，逐级回退到最近一个已发布的父级路径（最终回退到该语言首页），避免出现死链：

```typst
#import "@tola/address:0.0.0": join-route, output-url
#import "@tola/collection:0.0.0": group-by, index-by

#let translations-by-key = group-by(pages, key: p => p.key)
#let by-lang-and-key = (:)
#for (tag, items) in group-by(pages, key: p => p.locale.tag) {
  by-lang-and-key.insert(tag, index-by(items, key: p => p.key))
}

#let resolve-language-target(page, target-tag) = {
  let table = by-lang-and-key.at(target-tag, default: (:))
  if page.key in table { return table.at(page.key) }
  // 逐级向上回退到最近的已发布父页
  for depth in range(page.segments.len() - 1, -1, step: -1) {
    let fallback-key = join-route(page.segments.slice(0, depth))
    if fallback-key in table { return table.at(fallback-key) }
  }
  none
}

#let language-menu(page, locale-tags) = {
  html.nav(aria-label: "切换语言")[
    #for tag in locale-tags {
      let target = resolve-language-target(page, tag)
      if target == none { continue }
      let attrs = (href: output-url(target.output), lang: tag, hreflang: tag)
      if tag == page.locale.tag { attrs.insert("aria-current", "page") }
      html.a(..attrs, tag)
    }
  ]
}
```

= 链接本地化 <localize-body-links>

在多语言文档中，如果在每篇文章里手写 `/zh-hans/docs/install/` 或 `/en/docs/install/`，复制翻译时很容易漏改前缀。更好的方式是允许作者在正文里统一写无语言前缀的逻辑路径 `#link("/docs/install/")[安装]`，在正文外层用一条 `show link` 规则按当前页面语言改写：

```typst
#import "@tola/site:0.0.0": site

#let localize-link(el, current-lang-targets, translations) = {
  if type(el.dest) != str or not el.dest.starts-with("/") or el.dest.starts-with("//") {
    return el
  }
  if el.dest.contains(regex("[%?#]")) { return el }
  let key = if el.dest.ends-with("/") { el.dest } else { el.dest + "/" }
  if key not in translations { return el }

  // 当前语言有译文就跳当前语言，否则回退到默认语言
  let target = current-lang-targets.at(key, default: none)
  if target == none {
    let pool = translations.at(key)
    target = pool.find(p => p.locale.tag == site.language.tag)
    if target == none { target = pool.first() }
  }
  link(target.label, el.body)
}
```

#callout(title: "带锚点的跨页链接")[
  如果正文里写了带 `#fragment` 的路径（例如 `/docs/install/#verify`），需要把路径和片段拆开解析目标页的 `output-url`，再拼回 `"#" + fragment`，不要直接丢弃片段。
]

= `hreflang` <hreflang-and-feeds>

设置 `[site].origin` 后，在每个页面的 `<head>` 中为所有已发布译文输出 `hreflang` 关联标签，并为默认语言追加 `x-default`：

```typst
#let hreflang-links(translations) = {
  let tags = translations.map(t => html.link(
    rel: "alternate",
    hreflang: t.locale.tag,
    href: output-url(t.output, origin: site.origin),
  ))
  let default-page = translations.find(t => t.locale.tag == site.language.tag)
  if default-page != none {
    tags.push(html.link(
      rel: "alternate",
      hreflang: "x-default",
      href: output-url(default-page.output, origin: site.origin),
    ))
  }
  tags
}
```

订阅源（`@tola/feed`）也应按语言分别输出（如 `/zh-hans/feed.xml` 与 `/en/feed.xml`），并在对应语言页面的 `<head>` 中用 `<link rel="alternate" type="application/rss+xml">` 各自声明。
