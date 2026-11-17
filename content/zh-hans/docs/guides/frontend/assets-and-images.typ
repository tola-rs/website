#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "静态资源",
  description: "声明静态资源与缓存哈希，区分 Typst 编译字体与浏览器网页字体，并用 @tola/image 或官方模块生成响应式图片。",
  order: 300,
))

#title()

在 Typst 中调用 `read`、`json` 或 `image` 只在编译期读取文件，不会把它发布给浏览器。浏览器能请求到的静态文件来自三处：`[assets]` 静态声明、编译器按需产出的文件（`@tola/image`、`@tola/icon`、`asset(...)`），以及 `[[hooks.generate-outputs]]` 与模块钩子的输出。

= 静态资源 <static-assets>

在 `tola.toml` 中用 `files` 映射单文件，用 `trees` 映射目录树：

```toml
[assets]
cache-busting = true
files = [
  { source = "static/robots.txt", url = "/robots.txt" },
  { source = "static/logo.svg", url = "/media/logo.svg" },
]
trees = [
  { source = "static/styles", url-prefix = "/styles", include = ["static/styles/**/*.css"] },
]
```

`include` 默认为 `["."]`（匹配整个 `source` 目录），设为 `[]` 则不选中任何文件；`include` 与 `exclude` 均相对站点（或模块）根目录匹配。同一源文件同时命中 `files` 与 `trees` 时，显式的 `files` 条目优先，即使设为 `enable = false` 也不会被重叠的 `trees` 发布。目录树默认拒绝符号链接，需要发布文件符号链接时在对应 `trees` 条目上启用 `follow-file-symlinks = true`（目录符号链接不支持，应另写一条 `trees` 规则）。

在 Typst 中调用 `asset-url("/styles/main.css")` 引用已声明的静态文件。传入配置里声明的站点路径后，函数会校验该资源已启用、自动附加 `site.base-path`，并在开启 `cache-busting` 时追加 `?h=<hash>`。

= 字体 <fonts>

Typst 编译器使用的字体与浏览器渲染网页的字体彼此独立：

#code-group(
  (
    (
      label: "tola.toml",
      body: [```toml
      # 供 Typst 编译器用于 PDF、html.frame 公式/图表和钩子中的 SVG 光栅化
      [typst.fonts]
      paths = ["fonts/compiler"]
      system = false
      
      # 供浏览器通过 CSS @font-face 加载
      [assets]
      trees = [{ source = "static/fonts", url-prefix = "/fonts" }]
      ```],
    ),
    (
      label: "static/styles/fonts.css",
      body: [```css
      @font-face {
        font-family: "Inter";
        src: url("../fonts/inter.woff2") format("woff2");
        font-display: swap;
      }
      ```],
    ),
  ),
  label: "编译字体与网页字体分开配置",
)

运行 `tola inspect fonts` 可核对 Typst 编译器当前可见的字体列表。`--pure` 构建会屏蔽宿主机系统字体，离线或 CI 构建所需的编译字体应保存在站点目录或模块的 `[typst] fonts` 中。

= 图片 <images>

按输出场景选择图片方式：

#table(
  columns: (auto, 1fr),
  table.header([场景], [方式]),
  [PDF 或 `html.frame` 内部插图], [原生 `image("...")`。],
  [原样发布静态图或 SVG], [声明到 `[assets]`，配合 `html.img(src: asset-url(...))`。],
  [按需缩放与响应式 `srcset`], [使用 `@tola/image:0.0.0`（`img`、`image-srcset`、`resize-image`、`image-metadata`）。],
  [批量缩放整个 `[assets]` 图片目录],
  [添加官方 #link("/docs/extend/modules/#resize-images")[`resize-images` 模块]。],
)

`@tola/image` 在构建时按需生成并缓存衍生图，发布在 `_tola/images/` 下（返回 URL 已包含 `base-path`），原图不需要放进 `[assets]`：

```typst
#import "@tola/image:0.0.0": img, image-metadata, resize-image

// 自动生成多宽度 srcset 与原始像素宽高（避免布局抖动 CLS）
#img(
  path("/images/cover.png"),
  alt: "封面图",
  widths: (480, 960, 1440),
  sizes: "(max-width: 760px) 100vw, 720px",
  format: "webp",
  quality: 82,
)

// 生成单张裁剪缩略图（如文章卡片或 Open Graph 封面）
#let thumb = resize-image(
  path("/images/cover.png"),
  width: 1200,
  height: 630,
  op: "cover",
  format: "png",
)
#html.img(src: thumb.url, width: thumb.width, height: thumb.height, alt: "分享封面")
```

#callout(title: "封装图片组件时的路径解析")[
  传给 `@tola/image` 的字符串路径相对当前 `.typ` 文件解析。如果封装了一个 `figure-img(src, alt: ...)` 组件供其他目录的文章调用，应让调用方传入 `path("./photo.jpg")` 或以站点根目录 `/` 开头的绝对路径，避免在组件文件目录中找不到图片。
]

响应式函数 `img` 与 `image-srcset` 只接受位图，不接受 SVG；`resize-image` 仅在显式指定 `webp`、`png` 或 `jpg` 时光栅化 SVG。需要读取图片校正方向后的宽高与透明通道信息时，调用 `image-metadata(path(...))`。不想公开原图时，将原图保存在 `[assets]` 之外，让 `@tola/image` 只发布缩放后的衍生图即可。
