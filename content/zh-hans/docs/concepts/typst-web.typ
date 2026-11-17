#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "Typst 基础语法",
  description: "在 Tola 站点中编写正文、组件函数、页面模板、HTML 外壳与数学公式所需的 Typst 核心语法。",
  order: 10,
))

#title()

在 HTML 目标下编写 Typst 时，正文、标题、列表、公式和链接直接写原生 Typst 内容，页面结构与排版交给 `html.*` 元素和 CSS（`set page(...)` 等纸面排版规则不控制浏览器布局）。本页介绍编写 Tola 站点所需的语法与导出规则；完整的语言与排版说明可参阅 #link("https://typst.app/docs/")[Typst 官方文档] 与 #link("https://typst-doc-cn.github.io/tutorial/")[Typst 中文教程]。

= 正文与标题 <prose>

`.typ` 文件默认处于标记模式，常见正文写法直接对应语义化 HTML：

```typst
#title[实验记录]

把 *结论* 写在前面，_待验证问题_ 留在后面。行内公式 $x^2 + y^2$，
美元符号内侧留空格即为块级公式：

$ sum_(i=1)^n i = frac(n(n + 1), 2) $

= 参考链接 <links>

- #link("https://typst.app/")[Typst 文档]
- #link("https://tola.build/")[Tola 站点]
```

在默认 HTML 导出规则中，`#title[...]`（或无参 `#title()`，读取 `document(..., title: ...)` 的标题）导出为 `<h1>`，`=` 导出为 `<h2>`，`==` 导出为 `<h3>`。字号通过 CSS 调整，不要跳过标题层级。

- 给标题加标签（如 `= 参考链接 <links>`）后，可用 `#link(<links>)[参考链接]` 跳转；启用 `#set heading(numbering: "1.1")` 后，用 `@links` 可直接引用编号。
- 通过 `include` 把子文件嵌进某个小节时，用 `#set heading(offset: heading.offset + 1)` 可自动下移其标题层级。
- 同一个 Bundle 内共享标题与公式计数器。启用编号并希望每页独立从 1 开始时，在文档开头调用 `#counter(heading).update(0)` 和 `#counter(math.equation).update(0)`。

= 组件函数 <components>

模板代码涉及三种基本形式：

- `"文本"` 是纯字符串（`str`），用于路径、URL 和 HTML 属性；字符串中的 HTML 标签会被转义为普通文本，不会变成元素。
- `[文本]` 是内容值（`content`），可以嵌套粗体、公式、链接和其他组件；在代码中写 `[...]` 会切回标记模式，内部再次调用代码需加 `#`。
- `{...}` 是代码块：里面省略 `#`，`let` 绑定不输出内容，其余表达式的结果自动拼接。数组不会直接展开渲染，需要用 `for` 循环或 `.join()`。

下面写一个带可选标题和样式类的提示框组件，以及一个从数组生成卡片列表的函数：

```typst
#let callout(body, title: none, kind: "note") = html.aside(class: "callout " + kind)[
  #if title != none { html.strong(title) }
  #body
]

#let link-list(items) = html.ul(
  items.map(item => html.li(link(item.href, item.label))).join(),
)

#callout(title: "提示", kind: "tip")[
  用尾随 `[...]` 传入内容体，命名参数写在括号里。
]

#{
  let links = (
    (href: "/docs/start/overview/", label: "概览"),
    (href: "/docs/start/quick-start/", label: "快速上手"),
  )
  link-list(links)
}
```

紧跟函数调用后的 `[...]` 会作为末尾位置参数传给 `body`。跨行的数组定义与 `.filter(...)` / `.map(...)` 链式调用须放在 `#{ ... }` 或 `#( ... )` 中，否则换行后的 `.map(...)` 在标记模式下会被解析为普通正文。

= 模块与模板 <templates>

可将公共组件和页面外壳放在 `content/` 之外，通过 `import` 引入并用 `#show: template` 包裹页面：

#code-group(
  (
    (
      label: "templates/page.typ",
      body: [```typst
      #let page-layout(title-text, body) = html.html(lang: "zh-Hans")[
        #html.head[
          #html.meta(charset: "utf-8")
          #html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
          #html.title(title-text)
        ]
        #html.body[
          #html.main(class: "reading", body)
        ]
      ]
      ```],
    ),
    (
      label: "site.typ",
      body: [```typst
      #import "/templates/page.typ": page-layout
      
      #document("index.html", format: "html", title: "首页")[
        #show: page-layout.with("首页")
        #include "/content/index.typ"
      ]
      ```],
    ),
  ),
  label: "抽离页面模板",
)

- `import` 加载另一文件的导出定义，不继承调用者的局部变量，数据通过函数参数传递；`include` 将另一文件的内容直接插入当前位置。
- 以 `/` 开头的路径在站点代码中指向站点根目录，在模块代码中指向该模块根目录。读取或 `include` 文件不会自动发布它。
- `set` 设置后续元素的默认参数，`show` 拦截并重写匹配元素；不带选择器的 `#show: fn` 把剩余文档内容整体传给 `fn`。

= `context` <context>

依赖当前文档位置或全站收集结果的查询（例如 `current-document()`、`headings()`、`references()` 与计数器）必须放在 `context` 中延迟求值：

```typst
#import "@tola/document:0.0.0": current-document

#context {
  let doc = current-document()
  [当前输出路径：#raw(doc.output)]
}
```

#callout(kind: "warning", title: "tola-meta 与 all-sources 不要放进 context")[
  `tola-meta(...)` 必须在源文件顶层的普通代码中调用。放入 `context` 或带选择器的 `show` 规则后，源发现阶段无法读取到该元数据。
]

= HTML 元素 <html-shell>

类型化的 `html.*` 函数（如 `html.nav`、`html.aside`、`html.main`）接收标准 HTML 属性和一个内容体（空元素无内容体）；需要 `data-*` 或自定义标签时使用 `html.elem`：

```typst
#html.aside(class: "note")[语义化侧栏。]
#html.elem("aside", attrs: ("data-kind": "tip"))[带自定义属性的容器。]
```

自行构造完整的 `#html.html[...]` 外壳时需注意四点：

- 必须保留显式的 `#html.head[...]`，Typst 导出器需要向其中注入公式样式；同时自行补齐 `<meta charset>`、`viewport`、`<title>`、样式表和 SEO 标签。
- `html.script` 与 `html.style` 接收字符串；外部脚本传空字符串作为 body：`html.script("", src: url, defer: true)`。
- 需要 `target`、`rel` 等原始 HTML 属性时使用 `html.a(...)`。
- 自定义外壳不会自动摆放脚注，使用脚注或参考文献的站点需自行编写对应规则并检查输出。

= 标记与 HTML <markup-vs-html>

编写站点时，内容层与模板层适合用不同的写法：

- 正文文件（`content/`）尽量使用 Typst 标记和语义化组件函数（`= 标题`、`#link(...)`、列表、表格、数学公式、`#callout(...)`）。`@tola/document` 的 `headings()` 只识别原生 `heading`，`references()` 只识别原生 `link` 和 `ref`；如果在正文里直接手写 `html.h2` 或 `html.a`，目录生成、反向链接和双目标 PDF 输出都会漏掉这些内容。
- 页面模板与外壳组件（`site.typ`、`templates/`、`components/`）把 Typst 当成 HTML 生成器来用，直接写 `html.header`、`html.nav`、`html.main`、`html.aside` 和 `html.elem`。这样可以直接控制标签语义、`class`、`id`、`aria-*` 和 `data-*`，也避免内容块 `[...]` 产生多余的 `<p>` 包裹。
- 自定义组件放在两层之间：对外提供语义化的 Typst 函数接口（例如 `#callout(kind: "warning")[...]`），内部再按 `target()` 展开为 `html.*` 或分页排版块。

= 数学公式 <math>

公式默认导出为标准 `<math>`（MathML），文字可选中且无需前端脚本。MathML 使用浏览器字体而非 `[typst.fonts]` 中的编译器字体，需要统一数学字体时应把字体文件通过 `[assets]` 发布并用 CSS `@font-face` 加载，同时测试窄屏换行和深色主题对比度。

如果个别公式需要由 Typst 编译器按指定字体渲染成矢量图，可用 `html.frame` 转为内联 SVG：

```typst
#show math.equation: eq => if eq.at("block", default: false) {
  block(html.frame(eq))
} else {
  box(html.frame(eq))
}
```

`html.frame(...)` 产出 SVG 图像而非 HTML 布局容器（内部不能使用 `set page`），使用 `[typst.fonts]` 编译器字体，且不再保留 MathML 的可选中文本与无障碍语义。
