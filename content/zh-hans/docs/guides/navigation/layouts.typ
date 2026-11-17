#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "布局模板",
  description: "拆分基础 HTML 壳、按页面类型分发模板，并用同一份已发布页面列表驱动整站渲染。",
  order: 100,
))

#title()

Tola 没有内置模板继承语法，布局复用靠普通 Typst 函数完成：先在入口阶段将 `all-sources()` 校验、过滤、排序成一份统一的 `pages` 列表，再由基础壳函数和按类型拆分的模板函数负责渲染。

= 基础模板 <base-layout>

将 `<html>`、`<head>`、页眉、页脚收进一个 `base-page(...)` 函数，通过命名参数传入页面级内容（标题、额外的 `<head>` 标签、侧边栏和主体）：

```typst
// templates/base.typ
#import "@tola/address:0.0.0": asset-url, output-url
#import "@tola/site:0.0.0": site

#let base-page(
  page,
  nav-pages: (),
  head-extra: (),
  sidebar: none,
  body,
) = {
  document(page.output, format: "html", title: page.meta.title)[
    #html.html(lang: site.language.tag)[
      #html.head[
        #html.meta(charset: "utf-8")
        #html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
        #html.title[#page.meta.title | #site.title]
        #html.link(rel: "stylesheet", href: asset-url("/styles/site.css"))
        #for tag in head-extra { tag }
      ]
      #html.body[
        #html.header[
          #html.nav(aria-label: "主导航")[
            #for item in nav-pages {
              let attrs = (href: output-url(item.output))
              if item.output == page.output { attrs.insert("aria-current", "page") }
              html.a(..attrs, item.meta.title)
            }
          ]
        ]
        #html.div(class: "shell")[
          #if sidebar != none { sidebar }
          #html.main(id: "article", body)
        ]
      ]
    ]
  ]
}
```

主内容区标记 `id: "article"` 后，后续生成 RSS 全文（`@tola/feed`）或排除导航栏统计反向链接时都可以直接复用这个边界。

#callout(title: "自定义 html.html 时显式写入 meta")[
  在 `document(...)` 内直接返回 `#html.html[...]` 会绕过 Typst 默认的 HTML 壳，需要自行向 `html.head` 写入 `<meta charset="utf-8">`、`viewport` 与 `<title>`，或交由 `@tola/head` 的 `head-metadata(...)` 统一生成。
]

= 按类型分发 <dispatch-by-kind>

当站点同时包含首页、文档页、博客文章和独立页面时，根据 `route-segments`（或元数据字段）派生一个 `kind` 字段，再按 `kind` 调用不同的布局函数。

#code-group(
  (
    (
      label: "site/pages.typ",
      body: [```typst
      #import "@tola/address:0.0.0": join-route, output-of
      #import "@tola/schema:0.0.0" as s
      #import "@tola/source:0.0.0": all-sources, parse-sources
      
      #let base-schema = s.schema((
        title: s.non-empty(s.trim(str)),
        description: s.optional(str, default: ""),
        order: s.optional(int, default: 0),
        draft: s.optional(bool, default: false),
        permalink: s.optional(str, default: none),
      ))
      
      #let post-schema = s.schema((
        title: s.non-empty(s.trim(str)),
        description: s.optional(str, default: ""),
        published: s.date,
        tags: s.optional(array, default: ()),
        draft: s.optional(bool, default: false),
      ))
      
      #let page-kind(segments) = {
        let first = segments.at(0, default: none)
        if first == none { "home" }
        else if first == "docs" { "doc" }
        else if first == "blog" { if segments.len() == 1 { "blog-index" } else { "post" } }
        else { "page" }
      }
      
      #let select-pages() = {
        let pick-schema(source) = {
          if page-kind(source.route-segments) == "post" { post-schema } else { base-schema }
        }
        parse-sources(all-sources(), pick-schema)
          .filter(source => not source.meta.draft)
          .map(source => {
            let route = source.meta.at("permalink", default: none)
            let final-route = if route != none { route } else { join-route(source.route-segments) }
            (
              ..source,
              key: join-route(source.route-segments),
              kind: page-kind(source.route-segments),
              output: output-of(final-route),
            )
          })
      }
      ```],
    ),
    (
      label: "site.typ",
      body: [```typst
      #import "site/pages.typ": select-pages
      #import "templates/base.typ": base-page
      #import "templates/doc.typ": doc-page
      #import "templates/post.typ": post-page
      
      #let pages = select-pages()
      #let nav-pages = pages.filter(p => p.kind in ("home", "blog-index", "page"))
      #let docs = pages.filter(p => p.kind == "doc")
      #let posts = pages.filter(p => p.kind == "post")
      
      #for page in pages {
        if page.kind == "doc" {
          doc-page(page, docs, nav-pages: nav-pages)
        } else if page.kind == "post" {
          post-page(page, posts, nav-pages: nav-pages)
        } else {
          base-page(page, nav-pages: nav-pages)[#include page.file]
        }
      }
      ```],
    ),
  ),
  label: "统一页面模型与按类型分发",
)

`parse-sources` 接受函数参数，可以按文件路径为不同目录应用不同的 Schema（例如要求 `content/blog/` 下的文章必填 `published`，文档页不填）。

= 规则作用域 <show-rules>

`set` 和 `show` 规则遵循词法作用域：

- 放在 `document(...)` 外部的顶层规则（例如 `set text(lang: ...)`）对整座站点生效。
- 放在 `#html.main[...]` 内部的 `show` 规则只作用于正文（例如代码块高亮、标题锚点、站内链接改写），不会影响页眉、侧边栏或页脚。

```typst
#html.main(id: "article")[
  #show heading: it => render-heading(it)
  #show raw: render-code.with(dark-theme: code-themes.github-dark)
  #include page.file
]
```

`document(output, format: "html", title: ...)` 会自动设置文档标题，正文中的 `#title()` 渲染为 `<h1>`，其余 `= 一级标题` 对应 `<h2>`。

= 注意事项 <pitfalls>

- 草稿过滤放在构造 `pages` 的唯一入口处，不要在渲染页面时过滤一次、生成导航或 RSS 时又直接读取 `all-sources()`。
- 在内容块 `[...]` 中混排换行和 `html.elem(...)` 时，Typst 可能插入 `<p>` 包裹元素；拼装导航栏、按钮组或工具栏时，在代码模式 `{ ... }` 中连续调用 `html.span`、`html.a`、`html.elem`。
- 模板中使用的自定义 `state(...)`（例如待处理的代码块高亮行号）须在每篇文档开头重置，避免上一篇的残留状态跨页生效。
