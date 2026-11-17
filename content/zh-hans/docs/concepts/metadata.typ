#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "元数据",
  description: "使用 tola-meta 声明页面字段，通过 @tola/schema 做类型校验、跨字段约束与按目录分发。",
  order: 30,
))

#title()

Tola 不内置固定的 frontmatter 字段名。源文件在顶部通过 `tola-meta` 声明元数据，站点入口或主题再使用 `@tola/schema` 定义字段类型、默认值与校验规则。

= 声明元数据 <declare>

在每个内容源顶部调用一次 `tola-meta`（或主题封装的辅助函数，例如 `#post(title: ...)`）：

```typst
#import "@tola/source:0.0.0": tola-meta

#tola-meta((
  title: "构建模型",
  order: 10,
  draft: false,
  published: "2026-09-01",
))

#title()
```

#callout(kind: "warning", title: "声明位置限制")[
  `tola-meta` 必须位于文件顶层的普通代码中，不能放进 `context` 或带选择器的 `show` 规则。通过 `import` 加载的文件如果在自身顶层调用了 `tola-meta`，该声明只属于被导入的文件本身，不会附着到当前页面。
]

= 校验 <validate>

入口程序优先使用 `parse-sources(all-sources(), schema)`，而不是手写循环解析；遇到缺失字段或类型错误时，诊断会直接指向出错的源文件与字段路径：

```typst
#import "@tola/schema:0.0.0" as s
#import "@tola/source:0.0.0": all-sources, parse-sources

#let page-schema = s.schema((
  title: s.non-empty(s.trim(str)),
  order: s.optional(int, default: 0),
  draft: s.optional(bool, default: false),
  published: s.optional(s.date),
))

#let pages = {
  parse-sources(all-sources(), page-schema)
    .filter(source => not source.meta.draft)
}
```

- `schema((...))` 默认拒绝未知字段，拼错字段名会直接报错；确需保留未声明字段时传入 `unknown: "keep"`。
- `optional(T, default: ...)` 允许字段缺失并提供默认值，`nullable(T)` 允许显式 `none`。字段已填写但类型错误时直接失败，不会静默回退到默认值。
- 草稿同样参与源发现与 `parse-sources` 校验，因此草稿中的语法错误或类型错误（例如 `draft: "true"`）也会使 `tola check` 失败。

= 常用类型 <types-and-dates>

#table(
  columns: (auto, 1fr),
  table.header([组合器], [用途]),
  [`non-empty(trim(str))`], [由内向外求值：先裁剪首尾空白，再要求非空。],
  [`one-or-many(str)`], [同时接受单个值或数组，统一规整为数组（如 `tags`、`authors`）。],
  [`enum-of(("a", "b"))`], [限定枚举字符串值。],
  [`url-path` / `https-url`], [校验站内路径或合法 URL。],
  [`date`], [解析日历日期（如 `"2026-09-01"`）。],
  [`timestamp`], [解析带时区时间戳；结果的 `.rfc3339` 字段可直接传给 `@tola/feed` 与 `@tola/sitemap`。],
  [`partial-date`], [接受年份或年月（如 `"2026"`、`"2026-09"`）。],
  [`union(date, timestamp)`], [同时兼容日历日期与时间戳。],
)

对于既有普通页面又有博客文章的站点，可以用 `check(...)` 写跨字段规则，并把第二个参数传成函数，让 `parse-sources` 按路径动态选择 Schema：

```typst
#import "@tola/schema:0.0.0" as s
#import "@tola/source:0.0.0": all-sources, parse-sources

#let base-schema = s.schema((
  title: str,
  draft: s.optional(bool, default: false),
  published: s.optional(s.timestamp),
))

#let post-schema = s.check(
  base-schema,
  meta => if not meta.draft and meta.published == none {
    (s.issue("已发布的文章需要填写 published 字段", path: ("published",)),)
  } else { () },
  on: ("draft", "published"),
)

#let sources = parse-sources(
  all-sources(),
  source => if source.path.starts-with("blog/") { post-schema } else { base-schema },
)
```

= 主题约定 <theme-conventions>

`draft`、`order`、`permalink`、`layout` 等字段都不是 Tola 内核关键字，而是站点入口或主题的约定。切换主题前，可通过 `tola <模块别名> guide` 或主题文档核对支持的字段名。
