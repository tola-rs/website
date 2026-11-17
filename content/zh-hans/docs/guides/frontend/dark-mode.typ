#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "暗色主题",
  description: "搭建无闪烁的亮暗主题切换，用 query 单独发布静态 SVG，计算 WCAG 亮度折中色，并对比双份 SVG 与 CSS light-dark()。",
  order: 330,
))

#title()

页面文字和边框用 CSS 变量就能平滑切换亮暗主题，但编译期产出的静态 SVG（图表、流程图、内联公式帧）颜色已经写死在文件里。下面从站点主题切换讲到 SVG 的三种处理方式。

= 亮暗切换 <theme-toggle>

页面主题通常支持“跟随系统 + 手动覆盖”两层状态：CSS 变量默认响应浅色，并在 `:root[data-theme="dark"]` 下覆盖；为了避免刷新页面时先闪一下浅色再跳深色，在 `<head>` 里放一段极小的阻塞内联脚本提前设置 `data-theme`。

#code-group(
  (
    (
      label: "styles/theme.css",
      body: [```css
      :root {
        color-scheme: light;
        --bg: #f7f8f7;
        --fg: #0f1f1a;
        --border: #d4ddd9;
      }
      
      :root[data-theme="dark"] {
        color-scheme: dark;
        --bg: #1b1e1d;
        --fg: #e5e7e9;
        --border: #34393b;
      }
      ```],
    ),
    (
      label: "templates/head.typ（片段）",
      body: [```typst
      // 在 CSS 之前执行，首屏绘制前决定 data-theme
      #html.script("
        (function () {
          var saved = localStorage.getItem('theme');
          var dark = saved ? saved === 'dark' : matchMedia('(prefers-color-scheme: dark)').matches;
          if (dark) document.documentElement.dataset.theme = 'dark';
        })();
      ")
      ```],
    ),
  ),
  label: "CSS 变量与首屏防闪烁脚本",
)

= 单独发布 SVG <external-svg>

如果每篇文章直接把几十 KB 的 SVG 写进 HTML，页面体积会迅速膨胀，也无法利用浏览器缓存。在 Tola 里可以把 SVG 抽成独立文件：正文渲染时记录 `#metadata(...)` 并输出 `<img>`，再在入口顶层用 `query` 去重并用 `asset(...)` 发布。

```typst
#import "@tola/address:0.0.0": output-url
#import "@tola/hash:0.0.0": blake3, bytes-to-hex

#let svg-id(src) = bytes-to-hex(blake3(bytes(src))).slice(0, 8)

#let chart-block(src, alt: "") = {
  let id = svg-id(src)
  let out = "charts/" + id + ".svg"
  html.figure[
    #metadata((id: id, src: src, out: out)) <site-chart>
    #html.img(src: output-url(out), alt: alt, loading: "lazy")
  ]
}

// 在 site.typ 顶层所有 document(...) 之后调用一次
#let publish-charts() = context {
  let seen = (:)
  for item in query(<site-chart>) {
    let v = item.value
    if v.id in seen { continue }
    seen.insert(v.id, true)
    asset(v.out, render-chart-svg(v.src))
  }
}
```

= 折中对比度 <balanced-grey>

对线条图、标志或装饰性矢量图，如果只打算生成一份 SVG 同时放进亮、暗两种背景，颜色不能凭感觉随便选一个中灰，而是要按 WCAG 2 相对亮度把 sRGB 通道线性化后求几何均值：

$ L_"ink" = sqrt((L_"light" + 0.05)(L_"dark" + 0.05)) - 0.05 $

算出的灰度对亮底和暗底具有完全相同的对比度。在 Typst 里可以直接在编译期算出来：

```typst
#let _linear(v) = if v <= 0.04045 { v / 12.92 } else { calc.pow((v + 0.055) / 1.055, 2.4) }
#let _encoded(v) = if v <= 0.0031308 { 12.92 * v } else { 1.055 * calc.pow(v, 1 / 2.4) - 0.055 }

#let _luminance(color) = {
  let hex = color.to-hex()
  let ch(i) = int(hex.slice(1 + i * 2, 3 + i * 2), base: 16) / 255
  0.2126 * _linear(ch(0)) + 0.7152 * _linear(ch(1)) + 0.0722 * _linear(ch(2))
}

#let balanced-grey(light-bg, dark-bg) = {
  let l1 = _luminance(light-bg)
  let l2 = _luminance(dark-bg)
  let target = calc.sqrt((calc.max(l1, l2) + 0.05) * (calc.min(l1, l2) + 0.05)) - 0.05
  let pct = _encoded(target) * 100%
  rgb(pct, pct, pct)
}

#let ink = balanced-grey(rgb("#f7f8f7"), rgb("#1b1e1d")).to-hex() // #7b7b7b
```

这个方法有一个硬性的数学上限：即使亮底取纯白、暗底取纯黑，单色折中灰的对比度最高也只有约 `4.58:1`；实际页面通常会把纯白调柔、纯黑提亮（例如 `#f7f8f7` 与 `#1b1e1d`），此时 `#7b7b7b` 的对比度为 `3.97:1`。它满足 WCAG 对图形边框与图标的 `3:1` 要求，但达不到正文与图表文字的 `4.5:1` 标准。因此纯图形可以只出一份折中色 SVG，包含文字标签的图表（如流程图、坐标图）需要按主题分别配色。

= 双份 SVG <dual-vs-light-dark>

需要清晰文字或彩色调色板时，有两条常见方案：

#table(
  columns: (auto, 1fr, 1fr),
  table.header([方案], [适用场景], [局限]),
  [编译期双份 SVG],
  [外链 `<img src="...svg">` 图表，需要严格跟随站点手动切换 `data-theme`],
  [每张图多存一份文件，HTML 里放两个 `<img>` 由 CSS 显隐],

  [CSS `light-dark()`],
  [内联 `<svg>` 或普通页面样式，想只保留一份图形定义],
  [属于较新的 CSS Color 5 特性（旧浏览器不支持），且不适用于 `<img>` 外链 SVG 的手动主题切换],
)

双份 SVG 方案在 `publish-charts` 里遍历亮/暗两套调色板各写出一份文件，页面中用 CSS 切换显示（完整 Mermaid 示例见 #link("/docs/guides/typst/math-and-diagrams/")[公式与图表]）：

```css
.diagram-dark { display: none; }
:root[data-theme="dark"] .diagram-light { display: none; }
:root[data-theme="dark"] .diagram-dark { display: block; }
```

如果图表直接以内联 `<svg>` 放进页面（例如 `html.frame` 或手写内联 SVG），且目标用户浏览器版本较新，可以在 SVG 样式里使用 `light-dark(light-color, dark-color)`：

```css
:root { color-scheme: light; }
:root[data-theme="dark"] { color-scheme: dark; }

.inline-chart text {
  fill: light-dark(#0f1f1a, #e5e7e9);
}
.inline-chart path {
  stroke: light-dark(#007a63, #35c3a1);
}
```

#callout(kind: "warning", title: "light-dark() 的两处限制")[
  `light-dark()` 属于仍在逐步普及的 CSS Color 5 函数，旧版浏览器会直接忽略该声明，且必须配合 `color-scheme` 才生效。更重要的是，通过 `<img src="...">` 引入的外部 `.svg` 文件运行在独立文档上下文中，读不到宿主页面的 `data-theme` 属性——外部 SVG 内部即使写了 `light-dark()` 或 `@media (prefers-color-scheme: dark)`，也只能跟随操作系统设置，无法响应站点自己的深浅色切换按钮。
]
