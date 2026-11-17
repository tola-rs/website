#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "公式与图表",
  description: "权衡 HTML 原生 MathML 与 html.frame SVG 渲染公式，包裹 CeTZ、Fletcher 与 Mermaid 图表，并做好暗色模式适配。",
  order: 210,
))

#title()

Typst 的数学排版和绘图包（CeTZ、Fletcher、Lilaq 等）默认面向二维绝对坐标画布，而网页基于 HTML 文档流。处理公式和图表时主要考虑两件事：采用原生 MathML 还是 `html.frame` / 独立 SVG，以及暗色模式下如何保持配色清晰。

= 数学公式 <math>

在 HTML 导出中，数学公式有两条路线：

#table(
  columns: (auto, 1fr, 1fr),
  table.header([方案], [优点], [局限]),
  [原生 MathML（默认）],
  [体积小、可选中复制、随页面字号和颜色自动适配暗色模式],
  [不同浏览器对复杂矩阵、对齐环境和数学字体渲染存在差异],

  [`html.frame` 内联 SVG],
  [与 Typst PDF 排版效果完全一致，支持全部数学宏包和样式],
  [页面体积更大，需要单独处理暗色配色和行内基线对齐],
)

需要所有浏览器下完全一致的排版效果时，用 `show math.equation` 将公式包进 `html.frame`（并用 `target() == "html"` 保护 PDF 目标）：

```typst
#let math-svg(eq, alt: auto) = context {
  if target() != "html" { return eq }
  let is-block = eq.at("block", default: math.equation.block)
  let label-text = if alt == auto { eq.at("alt", default: math.equation.alt) } else { alt }
  let attrs = (
    class: if is-block { "math-block" } else { "math-inline" },
    role: "math",
  )
  if label-text != none { attrs.insert("aria-label", label-text) }

  if is-block {
    html.elem("div", attrs: attrs, html.frame(eq))
  } else {
    html.elem("span", attrs: attrs, box(html.frame(eq)))
  }
}

#show math.equation: math-svg
```

行内公式用 `box(html.frame(eq))` 防止打断段落流，块级公式放进 `overflow-x: auto` 容器避免撑破窄屏；需要无障碍描述时在公式上写 `math.equation(alt: "欧拉恒等式", $e^(i pi) + 1 = 0$)`。`html.frame` 会把字形路径固化进 SVG，`--pure` 构建时须在 `[typst.fonts]` 中提供数学字体（如 New Computer Modern Math）。

= CeTZ 与 Fletcher <cetz-and-fletcher>

CeTZ 和 Fletcher 绘制的图形不能直接映射成 HTML 语义标签，在 HTML 模式下必须通过 `html.frame(...)` 光栅化为内联矢量 SVG。为了同一份源码既能出网页又能编 PDF，封装一层辅助函数：

```typst
#import "@preview/cetz:0.3.4"
#import "@preview/fletcher:0.5.7" as fletcher

#let web-frame(body, class: "diagram-frame") = context {
  if target() == "html" {
    html.figure(class: class, html.frame(body))
  } else {
    body
  }
}

#let canvas(..args) = web-frame(cetz.canvas(..args))
#let diagram(..args) = web-frame(fletcher.diagram(..args))
```

#callout(kind: "warning", title: "不要双重包裹 html.frame")[
  如果外层已经用 `html.frame(...)` 包裹了整个 `cetz.canvas` 或 `fletcher.diagram`，且图内节点包含数学公式，要确保外层 `show math.equation: math-svg` 不会在 `html.frame` 内部再次触发——否则内层会试图把 HTML 元素塞进 paged frame。最简做法是在 `web-frame` 里临时恢复默认规则：`show math.equation: it => it`。
]

= Mermaid 图表 <mermaid>

不想在浏览器端加载几百 KB 的 Mermaid 运行时脚本时，可以在编译期用 `@preview/merman` 直接把 #raw("```mermaid") 代码块渲染成静态 SVG，再通过 #link("/docs/guides/typst/query/")[Bundle 顶层 `query` 汇总] 发布到独立文件：

```typst
// 1. 拦截 mermaid 代码块，记录 metadata 并输出 <img>
#let mermaid-block(source) = {
  let id = diagram-id(source.text)
  html.div(class: "mermaid-diagram")[
    #metadata((id: id, source: source.text)) <mermaid-diagram>
    #html.img(class: "diagram-light", src: output-url("diagrams/" + id + "-light.svg"), alt: "")
    #html.img(class: "diagram-dark", src: output-url("diagrams/" + id + "-dark.svg"), alt: "")
  ]
}

// 2. 顶层去重并分别生成亮/暗两套 SVG
#let publish-mermaid() = context {
  let seen = (:)
  for item in query(<mermaid-diagram>) {
    let v = item.value
    if v.id in seen { continue }
    seen.insert(v.id, true)
    import "@preview/merman:0.5.0": mermaid-svg
    for (mode, palette) in themes {
      asset(
        "diagrams/" + v.id + "-" + mode + ".svg",
        mermaid-svg(v.source, site-config: merman-config(palette), scoped-css: edge-label-css(palette)),
      )
    }
  }
}
```

Mermaid 默认把连线标签背景设成半透明，箭头会穿过文字；将 `themeVariables.edgeLabelBackground` 设为与画布一致的实底色并在 `scoped-css` 里加 `.edgeLabel rect{opacity:1!important}` 可断开文字背后的线条。在 Mermaid 源码开头写 `accTitle:` 和 `accDescr:`，模板即可提取为 `<img>` 的 `alt` 文本。

= 暗色模式 <dark-mode>

不同图表类型适配暗色模式的方式不同，按需选择，避免直接用 `filter: invert(1)` 导致语义色失真：

#code-group(
  (
    (
      label: "纯黑白公式（CSS 反转或改色）",
      body: [```css
      /* 单色 html.frame 公式：通过 CSS filter 或 currentColor 适配 */
      :root[data-theme="dark"] .math-block svg,
      :root[data-theme="dark"] .math-inline svg {
        filter: invert(0.92) hue-rotate(180deg);
      }
      ```],
    ),
    (
      label: "彩色图表（双主题 SVG 切换）",
      body: [```css
      /* 亮暗各出一份 SVG，保证节点边框、填充和文字对比度可控 */
      .diagram-dark { display: none; }
      
      :root[data-theme="dark"] .diagram-light { display: none; }
      :root[data-theme="dark"] .diagram-dark { display: block; }
      ```],
    ),
  ),
  label: "公式与图表的暗色样式",
)

使用 `html.frame` 渲染彩色 CeTZ/Fletcher 图表时，如果也要精确控制暗色配色，可以让组件封装分别传入亮/暗两套调色板参数，在 HTML 模式下输出两个带 `.diagram-light` / `.diagram-dark` 的 `html.frame`；如果只面向黑白学术配图，给 SVG 容器加轻度 `invert` 即可。关于亮暗主题切换、单份 SVG 的 WCAG 亮度折中色算法以及 `light-dark()` 的限制，见 #link("/docs/guides/frontend/dark-mode/")[暗色主题]。
