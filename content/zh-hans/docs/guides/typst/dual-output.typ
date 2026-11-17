#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "导出 PDF",
  description: "利用 Typst target() 在同一份入口里把单篇源码同时编译为网页和可下载 PDF，并隔离分页排版规则。",
  order: 230,
))

#title()

Typst 同时支持分页排版和 HTML 导出。在 Tola 里，一份 `.typ` 源文件可以在同一次构建中产出两个 `#document(...)`：一个 `format: "html"` 用于在线阅读，一个 `format: "pdf"` 供下载或打印。

= 双格式输出 <emit-both>

通过元数据字段（例如 `pdf: true`）决定哪些页面需要附带 PDF，然后在 `site.typ` 中为它们同时调用两次 `document(...)`：

```typst
#import "@tola/address:0.0.0": join-route, output-of, output-url
#import "@tola/schema:0.0.0" as s

#let page-schema = s.schema((
  title: str,
  pdf: s.optional(bool, default: false),
))

#for page in pages {
  let pdf-output = if page.meta.pdf {
    let dir = join-route(page.route-segments).trim("/", at: start)
    dir + "article.pdf"
  } else {
    none
  }

  // 1. HTML 版本
  document(page.output, format: "html", title: page.meta.title)[
    #html.html(lang: "zh-Hans")[
      #html.head[#html.title(page.meta.title)]
      #html.body[
        #html.header[
          #if pdf-output != none {
            html.a(href: output-url(pdf-output), download: "")[下载 PDF]
          }
        ]
        #html.main[#include page.file]
      ]
    ]
  ]

  // 2. PDF 版本
  if pdf-output != none {
    document(pdf-output, format: "pdf", title: page.meta.title)[
      #set page(paper: "a4", margin: (x: 2.2cm, y: 2.4cm), numbering: "1 / 1")
      #set text(font: "Noto Serif CJK SC", size: 10.5pt)
      #set par(justify: true, leading: 0.75em)
      #title()
      #include page.file
    ]
  }
}
```

用 `output-url(pdf-output)` 生成下载链接会自动附带 `site.base-path`，并被 `tola check` 纳入站内链接校验。

= `target()` 分支 <target-guards>

如果源文件或共用组件里直接写了 `#set page(...)`、`#place(...)`、`#v(1fr)` 或 `html.div(...)`，同一份文件被分别编译为 HTML 和 PDF 时会产生警告或报错。用 `context if target() == "..."` 按当前输出目标分支：

- `target() == "html"`：当前处于 HTML 文档中。
- `target() == "paged"`：当前处于 PDF、PNG 或 SVG 分页文档中。

#code-group(
  (
    (
      label: "共用组件按目标分支",
      body: [```typst
      // components/callout.typ
      #let callout(title: none, body) = context {
        if target() == "html" {
          html.aside(class: "callout")[
            #if title != none { html.p(class: "callout-title", title) }
            #body
          ]
        } else {
          block(
            width: 100%,
            inset: 10pt,
            radius: 4pt,
            fill: luma(245),
            stroke: (left: 2.5pt + rgb("#0f766e")),
          )[
            #if title != none [*#title*\ ]
            #body
          ]
        }
      }
      ```],
    ),
    (
      label: "源文件中安全使用分页规则",
      body: [```typst
      // content/papers/guide.typ
      #show: body => context {
        if target() == "paged" {
          set heading(numbering: "1.1")
          body
        } else {
          body
        }
      }
      
      // 仅在 PDF 中强制换页
      #context if target() == "paged" { pagebreak() }
      ```],
    ),
  ),
  label: "按 target() 适配 HTML 与 PDF",
)

= PDF 站内链接 <cross-format-links>

在网页里常见的站内链接（如 `#link("/docs/start/")[开始使用]`）直接编进 PDF 时，由于脱离了站点域名，相对路径在本地 PDF 阅读器里打不开。为 PDF 分支加一条 `show link` 规则，把站内路径补全为带 `site.origin` 的绝对 URL：

```typst
#import "@tola/address:0.0.0": route-url
#import "@tola/site:0.0.0": site

#let pdf-links(body) = {
  show link: it => {
    if type(it.dest) == str and it.dest.starts-with("/") and site.origin != none {
      link(route-url(it.dest, origin: site.origin), it.body)
    } else {
      it
    }
  }
  body
}
```

= 字体 <fonts-and-size>

- HTML 文本使用浏览器 CSS 字体，PDF 由 Typst 编译器直接嵌入字形；在 CI 或 `--pure` 模式下产出中文 PDF 时，将所需字体放进站点目录并在 `[typst.fonts]` 中声明。
- 通过元数据字段（如 `pdf: true`）只为需要下载的简历、讲义或长文档开启双输出，避免在 `tola dev` 下为全部页面重复做分页排版。
- 双目标文档中的插图建议封装一层辅助函数，HTML 分支走 `@tola/image` 的 `img(...)`，PDF 分支走原生 `image(...)`。
