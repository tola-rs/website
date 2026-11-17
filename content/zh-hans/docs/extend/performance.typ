#import "@tola/source:0.0.0": tola-meta

#tola-meta((
  title: "构建性能",
  description: "理解单 Bundle 增量编译边界，通过钩子复用、精简依赖监听和减少 Typst 重复计算加快大型站点的 dev 与构建速度。",
  order: 40,
))

#title()

页面数量上百、接入样式编译、搜索索引或大量自动生成文档后，`tola dev` 与全量 `tola build` 的耗时主要来自两部分：外部钩子重复执行，以及 Typst 单 Bundle 内部的重复求值。

= 钩子复用 <hook-reuse>

在 `tola dev` 会话里，默认 `dev = "run"` 的钩子会在每次保存时重新运行。对不依赖网络或当前时间的 `before-build` 和 `generate-outputs` 钩子，改为 `dev = "reuse"` 并收窄 `rerun-on`：

```toml
[[hooks.before-build]]
name = "styles"
nu = "tools/styles.nu"
dev = "reuse"
rerun-on = {
  include = ["styles", "**/*.typ"],
  exclude = ["public", ".tola", "vendor", "generated", "content/*/docs/reference/**"],
}
generates = ["generated/styles/site.css"]
```

- 仅处理品牌图标、字体或参考数据的钩子不要把 `content/` 放进 `rerun-on`，避免修改正文触发外部进程重跑。
- 读取全站 HTML 快照的重型 `generate-outputs` 钩子（如全文搜索索引或全量图片压缩）在 `dev` 下设为 `"skip"`，只在 `tola build` 与 `tola preview` 中执行。
- 需要跨多次构建复用中间结果时，将缓存写入 `(get-hook).cache-dir` 并把 `get-hook --rerun-on-digest` 拼进缓存键；一次性临时文件写到 `(get-hook).temp-dir`。
- `before-build` 脚本写出前先比对暂存产物与目标文件内容，完全一致时跳过覆盖，避免修改时间戳触发下游重算。

= 模板开销 <typst-hotspots>

整座站点编译进单个 Typst Bundle，文件读取和函数求值共享增量记忆化，但模板逻辑本身仍按页面执行：

- 将较大的 JSON / 数据文件加载和索引表构建提到独立模块顶层求值一次，不要在每个页面渲染函数里反复 `json(...)`。
- 避免在 `show heading` 等高频规则中对整页做 $O(N^2)$ 扫描：对已经附带显式 `<label>` 的标题直接返回 `str(section.label)`，只在缺失标签时计算 slug 去重表。
- 跨页面复用的 Mermaid 或矢量图使用 #link("/docs/guides/typst/query/")[顶层 `query` 汇总] 配合 `@tola/hash` 去重，每个唯一内容只编译和发布一次。
- 双目标输出（HTML + PDF）只在元数据显式开启的页面上触发，不要在 `tola dev` 下为全站默认生成 PDF。

= 增量编译边界 <incremental-boundary>

Typst 的增量编译（comemo）按文件与函数调用粒度缓存求值结果：

- 只改动单篇 `.typ` 正文且不影响元数据、共享导航和反链集合时，其余未受影响页面的求值可命中缓存。
- 修改 `title`、`order` 或增删文件会改变 `pages` 列表，依赖 `pages` 渲染侧边栏或导航栏的页面会重新求值。
- 在正文模板中调用全站范围的 `query(...)`（例如未限定范围的 `query(heading)`）会让每页依赖全站状态；只查本页元素时始终使用 `headings()` 或 `selector(...).within(current-document().location)`。

= 排查耗时 <profiling>

用内置命令核对哪些钩子参与了当前模式、实际顺序和单步耗时：

```sh
tola inspect config --mode dev
tola build --json --pretty
```

并行钩子互相抢占 CPU 或磁盘 IO 时，在 `tola.toml` 调整 `[build].hook-jobs` 限制并发数，排查顺序问题时可临时设 `[build].par-hooks = false`。验证缓存影响时，在开发模式加 `tola dev --no-reuse` 强制重跑全部钩子做对照。
