#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "全站搜索",
  description: "在编译期导出轻量搜索索引 JSON，或通过 generate-outputs 钩子接入外部静态搜索索引工具。",
  order: 320,
))

#title()

静态站点的全文搜索通常有两条路径：几十到上百页的小站可以直接在 Typst 里导出 JSON 索引，在前端用普通匹配或轻量搜索库查询；页面更多、需要分词与分片加载时，通过 `generate-outputs` 钩子接入外部索引工具。

= 轻量 JSON 索引 <json-index>

如果只需要按标题、描述和标签检索，不需要额外安装工具，直接在 `site.typ` 顶层用 `asset(...)` 输出一份精简的 `search-index.json`：

```typst
#import "@tola/address:0.0.0": output-url
#import "@tola/document:0.0.0": plain-text

#let search-entries = pages.map(p => (
  title: plain-text(p.meta.title),
  description: p.meta.description,
  url: output-url(p.output),
  kind: p.kind,
))

#asset("search-index.json", json.encode(search-entries))
```

在模板中把 `output-url("search-index.json")` 挂到页面属性上，用户打开搜索框时再异步 `fetch`，避免阻塞首屏加载。

= 外部索引工具 <external-indexer>

当站点需要正文全文检索、中文分词与按需分片加载时，在 `[[hooks.generate-outputs]]` 中对刚编译好的 HTML 快照建索引（常见工具包括 Pagefind、TinySearch、MiniSearch 等）。下面以 Pagefind 为例。

== 索引边界 <indexer-scope>

索引工具默认会扫描整页 `<body>`，容易把页眉、侧边栏、页内目录和按钮文案混进结果。在模板里显式划出正文范围并忽略导航区：

```typst
// 附加页面类型供前端筛选
#html.elem("meta", attrs: (
  name: "page-kind",
  content: page.kind,
  "data-pagefind-filter": "kind[content]",
  "data-pagefind-meta": "kind[content]",
))

// 正文容器作为索引范围
#html.elem("main", attrs: (id: "article", "data-pagefind-body": ""))[
  #include page.file
]

// 侧边栏与页内目录不参与索引
#html.elem("aside", attrs: (class: "sidebar", "data-pagefind-ignore": ""))[
  ...
]
```

`404.html` 或重定向页不要加 `data-pagefind-body`，或者直接在 `<html>` 上标记 `data-pagefind-ignore="all"`。

== 构建钩子 <indexer-hook>

`generate-outputs` 阶段中，`(get-hook).input-dir` 指向本轮编好的 HTML 目录，`(get-hook).output-dir` 是随站发布的输出暂存目录。由于改动任意页面都会更新 HTML 快照，开发期设为 `dev = "skip"`（在 `tola build`、`tola check` 与 `tola preview` 中照常执行）：

#code-group(
  (
    (
      label: "tola.toml",
      body: [```toml
      [[hooks.generate-outputs]]
      name = "search"
      nu = "tools/search.nu"
      dev = "skip"
      outputs = [{ tree = "pagefind" }]
      ```],
    ),
    (
      label: "tools/search.nu",
      body: [```nu
      use tola get-hook
      
      def main [] {
        let hook = get-hook
        let out = ($hook.output-dir | path join "pagefind")
        mkdir $out
        ^npx --no-install pagefind --site $hook.input-dir --output-path $out
      }
      ```],
    ),
  ),
  label: "generate-outputs 建索引示例",
)

在模块主题中，可以把 `dev` 绑定到模块选项（如 `dev = { option = "search.dev" }`），并将索引输出到 `_tola-modules/{name}/pagefind`。

== 前端加载 <indexer-client>

通过 `output-url(...)` 将索引脚本地址写到 HTML 属性上，避免硬编码路径在非根 `site.base-path` 下失效：

```typst
#import "@tola/address:0.0.0": output-url

#html.elem("div", attrs: (
  id: "search-root",
  "data-search-url": output-url("pagefind/pagefind.js"),
))[]
```

```js
const root = document.getElementById("search-root");
let index = null;

async function runQuery(term) {
  try {
    if (!index) {
      index = await import(root.dataset.searchUrl);
      await index.init();
    }
    const res = await index.search(term);
    return await Promise.all(res.results.slice(0, 10).map((r) => r.data()));
  } catch {
    // tola dev 下跳过建索引时直接回退空结果
    return [];
  }
}
```

#callout(title: "本地调试搜索")[
  需要本地验证索引与分词效果时，运行 `tola preview`（会完整跑完 `generate-outputs`），或在开发期临时将钩子的 `dev` 改为 `"run"`。
]
