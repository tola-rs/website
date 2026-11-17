#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "路由",
  description: "区分源路径、站点路由、输出路径与浏览器 URL，处理中文 slug、permalink 与子路径部署。",
  order: 20,
))

#title()

Tola 通过 `@tola/address:0.0.0` 将源文件位置、站点路由、输出路径和浏览器 URL 分为四层，避免子路径部署或跨模块引用时路径错位。

= 路径层级 <layers>

假设站点部署在 `https://example.com/docs/`（`origin = "https://example.com"`，`base-path = "/docs/"`）：

```mermaid
flowchart LR
  accTitle: 路径、输出与浏览器 URL 转换
  accDescr: 内容源经站点路由与 output-of 得到输出路径，静态资源经 asset-url、页面与钩子产物经 output-url 加上 base-path 得到最终浏览器 URL。
  subgraph pages["内容页面"]
    direction TB
    src["content/guide/install.typ"]
    route["路由 /guide/install/"]
    out["输出 guide/install/index.html"]
    src --> route -->|output-of| out
  end
  subgraph other["静态资源与钩子"]
    direction TB
    asset["[assets] /site.css"]
    hook["钩子产物 _tola-modules/..."]
  end
  subgraph urls["浏览器 URL（含 base-path）"]
    direction TB
    u1["/docs/guide/install/"]
    u2["/docs/site.css?h=..."]
    u3["/docs/_tola-modules/..."]
  end
  out -->|output-url| u1
  asset -->|asset-url| u2
  hook -->|output-url| u3
```

#table(
  columns: (auto, 1fr),
  table.header([层级], [示例与含义]),
  [源路径 (`source.path`)],
  [`guide/install.typ`，相对 `content-dir`；`source.file` 是可直接传给 `include` 的原生路径。],

  [路由段 (`source.route-segments`)],
  [`("guide", "install")`，由文件目录推导的默认建议，可自由加前缀、改写或 `slugify`。],

  [站点路由 (`route`)], [`/guide/install/`，以 `/` 开头、不含 `base-path`、未做百分号编码的逻辑路径。],
  [输出路径 (`output`)], [`guide/install/index.html`，相对 `publish-dir`，传给 `document(...)` 和 `asset(...)`。],
  [浏览器 URL], [`/docs/guide/install/` 或 `https://example.com/docs/guide/install/`，已附带 `base-path` 且已编码。],
)

= 路由映射 <routes-and-outputs>

`join-route` 将路径段数组拼成带首尾 `/` 的路由，`output-of` 将路由转为输出路径，`route-of` 做反向转换：

#table(
  columns: (1fr, 1fr),
  table.header([传给 `output-of` 的路由], [Bundle 输出路径]),
  [`/`], [`index.html`],
  [`/guide/`], [`guide/index.html`],
  [`/guide`], [`guide`（无后缀文件）],
  [`/sitemap.xml`], [`sitemap.xml`],
)

带尾斜杠的 `/guide/` 对应目录页 `guide/index.html`，不带尾斜杠的 `/guide` 对应普通文件 `guide`。另外，`content/about.typ` 与 `content/about/index.typ` 都会默认推导出 `about/index.html`，同时保留两者会触发输出路径冲突。

如果需要规整路径大小写、空格或支持自定义 `permalink`（迁移源文件时保持旧 URL 不变），在计算路由时统一处理：

```typst
#import "@tola/address:0.0.0": join-route, output-of, slugify

#let page-output(source) = {
  let route = if source.meta.permalink != none {
    source.meta.permalink
  } else {
    join-route(source.route-segments.map(seg => slugify(seg, language: "zh")))
  }
  output-of(route)
}
```

只要菜单、上下篇、RSS 和站点地图都复用同一个 `page.output`，改用 `permalink` 后全站链接都会自动保持一致。

= 子路径 <browser-urls>

部署在子路径或需要绝对地址（canonical、RSS、sitemap）时，在 `tola.toml` 配置 `[site]`：

```toml
[site]
origin = "https://example.com"
base-path = "/docs/"
```

`origin` 只放协议、主机和可选端口；`base-path` 必须以 `/` 开头和结尾（根域名部署为 `"/"`）。在 Typst 代码中使用 `@tola/address` 生成链接，不要手拼前缀：

```typst
#import "@tola/address:0.0.0": output-url, route-url
#import "@tola/site:0.0.0": site

#let output = "guide/install/index.html"
#let href = output-url(output)                      // "/docs/guide/install/"
#let full = output-url(output, origin: site.origin) // "https://example.com/docs/guide/install/"

#assert.eq(href, route-url("/guide/install/"))
#link(href)[安装说明]
```

#table(
  columns: (auto, auto, 1fr),
  table.header([函数], [输入], [行为]),
  [`output-url`],
  [输出路径（如 `page.output` 或钩子产物路径）],
  [自动附加 `base-path`、百分号编码，并将 `index.html` 折叠为 `/`；构建钩子结束后统一校验。],

  [`route-url`], [逻辑路由（如 `"/guide/install/"`）], [自动附加 `base-path` 并编码。],
  [`asset-url`],
  [`[assets]` 声明的站点路径（如 `"/styles/site.css"`）],
  [立即校验该资产已声明且启用；保留 `index.html` 文件名；开启 `cache-busting` 时附加 `?h=<hash>`。],
)

页内片段（如 `#install`）拼在返回 URL 之后。手写的纯 HTML 链接需自行处理 `base-path`。处理已百分号编码的站点路径时，先去掉 `base-path`，用 `decode-url-path` 解码一次，再传给 `output-of`。

= 页内锚点 <fragments>

给原生标题加上标签 `= 安装 <install>` 后，用 `#link(<install>)[安装]` 即可跳转，Tola 会把标签名导出为 HTML `id`。

#callout(title: "未被引用的原生标签不会输出 id")[
  原生标题只有在被站内链接引用时才会导出 `id`。如果需要不依赖站内链接、供外部长期引用的稳定锚点，可使用显式 ID（如 `#html.h2(id: "install")[安装]`，但手写 `html.h2` 不进入原生 `headings()`），或在模板的 `show heading` 规则中为所有大纲标题统一生成 `id`。
]

= 路径根 <roots>

- 在站点入口或内容文件中，`/` 指向站点根目录。
- 在模块代码中，`/` 指向该模块根目录。模块需要读取消费站点内的文件（如钩子生成的 JSON）时，使用 `@tola/site:0.0.0` 的 `project-path("generated/data.json")`；引入站点正文始终传入 `source.file`。
- 模块声明的 `[assets]` 发布在 `/_tola-modules/<模块别名>/` 下（自动受 `base-path` 影响）。在模块内部通过 `get-module().assets.files` 读取编译期输入，通过 `get-module().assets.urls` 获取浏览器 URL。

完整函数签名见 #link("/docs/reference/packages/address/")[`@tola/address`] 参考。
