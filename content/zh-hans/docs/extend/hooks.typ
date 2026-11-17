#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "构建钩子",
  description: "在编译前、产出阶段和发布后挂载 Nu 脚本或外部程序，配置复用缓存与诊断上报。",
  order: 20,
))

#title()

需要编译前端样式与脚本、准备外部数据、生成搜索索引或自动部署时，可以通过 `[[hooks.<阶段>]]` 将任务接入构建管线。每条钩子运行一次即退出，文件监听与重建调度始终由 Tola 管理。

= 运行阶段 <stages>

```mermaid
flowchart LR
  accTitle: 构建钩子三阶段
  accDescr: before-build 在编译前准备输入，generate-outputs 读取编译快照追加产物，after-publish 在发布目录写入后执行。
  subgraph s1["1. 编译前"]
    direction TB
    h1["before-build\n站点先 → 模块后"]
  end
  subgraph s2["2. 编译与产出"]
    direction TB
    b["Typst Bundle + [assets]"]
    h2["generate-outputs\n模块先 → 站点后"]
    b -->|inputDir| h2
  end
  subgraph s3["3. 发布后"]
    direction TB
    p["原子写入 publish-dir"]
    h3["after-publish\n模块先 → 站点后"]
    p -->|inputDir| h3
  end
  h1 -->|generates| b
  h2 -->|outputs| p
```

#table(
  columns: (auto, 1fr, auto, auto, auto),
  table.header([阶段], [用途], [`build`], [`check`/`preview`], [`dev` 默认]),
  [`before-build`], [在源发现前生成 Typst 源、数据文件或静态资源输入], [运行], [运行], [`"run"`],
  [`generate-outputs`], [读取已编译页面与资产，产出随站发布的最终文件], [运行], [运行], [`"run"`],
  [`after-publish`], [读取已写入的发布目录（部署、校验、通知）], [运行], [不运行], [`"skip"`],
)

模块打包另有一个发版期阶段 `before-pack`（见 #link("/docs/extend/authoring-modules/")[编写模块]）。`tola query`、`tola nu`、`tola inspect` 与 `tola vendor` 不执行构建钩子。

= 执行顺序 <declaration>

每条钩子需要 `name`，并在 `nu = "path/to/script.nu"`（可配 `args`）和 `argv = ["tool", ...]` 之间二选一。`argv` 直接执行目标程序，不经过 Shell，也不做通配符或环境变量展开。运行时工作目录为站点根目录，`nu` 脚本路径相对声明它的站点或模块目录解析。

钩子默认启用。可以通过 `enable = false` 关闭，或用 `enabled-by = "search.enabled"` 绑定布尔选项（站点钩子读取顶层 `[options]`，模块钩子读取合并后的模块选项；键名含点号时加引号，例如 `'"search.enable"'`）。

同一站点或模块实例内，按 `order`（默认 `0`）从小到大执行；相同 `order` 默认并发，可通过 `[build].par-hooks = false` 改为串行，或用 `[build].hook-jobs` 限制并发数。运行 `tola inspect config --mode dev` 可核对最终顺序与复用状态。

= `before-build` <before-build>

该阶段用来生成供 Typst 或 `[assets]` 读取的文件（必须位于 `publish-dir` 之外），并在 `generates` 中声明全部输出路径。下面展示一个完整闭环：钩子读取 `data/` 生成汇总 JSON，再由 Typst 直接 `json(...)` 读取：

#code-group(
  (
    (
      label: "tola.toml",
      body: [```toml
      [[hooks.before-build]]
      name = "site-stats"
      nu = "tools/stats.nu"
      dev = "reuse"
      rerun-on = { include = ["data/**/*.json"] }
      generates = ["generated/stats.json"]
      ```],
    ),
    (
      label: "tools/stats.nu",
      body: [```nu
      def main [] {
        let count = (glob "data/**/*.json" | length)
        mkdir generated
        { files: $count } | to json | save --raw --force generated/stats.json
      }
      ```],
    ),
    (
      label: "site.typ（片段）",
      body: [```typst
      #let stats = json("/generated/stats.json")
      共发现 #stats.files 份数据文件。
      ```],
    ),
  ),
  label: "before-build 生成并消费数据",
)

`generates` 中的路径相对站点根目录，钩子退出时必须全部存在。生成数据或静态文件不会自动发布，需要发布的须另在 `[assets]` 中声明；写入 `content-dir` 的 `.typ` 文件则会参与随后的源发现。

= `generate-outputs` <generate-outputs>

进入该阶段时，`(get-hook).input-dir`（只读）存放本轮编译出的页面与静态资源，`(get-hook).output-dir` 是每次都为空的暂存目录，用来写出在 `outputs` 中声明的产物：

```toml
# 模块 tola-module.toml
[[hooks.generate-outputs]]
name = "search-index"
nu = "tools/search.nu"
dev = "skip"
outputs = [{ file = "_tola-modules/{name}/search.json" }]
```

```nu
use tola [get-hook get-module query]

def main [] {
  let mod = get-module
  let dest = (get-hook).output-dir | path join "_tola-modules" $mod.name "search.json"
  mkdir ($dest | path dirname)
  query $"($mod.name).pages" | to json | save --raw $dest
}
```

`outputs` 接受 `{ file = "..." }` 或 `{ tree = "..." }`（相对发布根目录，不含 `base-path`）。声明的路径必须全部写出，未声明的文件会被拒绝，也不能覆盖站点页面或其他钩子的产物。在 Typst 中通过 `output-url(...)` 链接钩子产物；它们不属于 `[assets]`，不会自动压缩或加哈希。

同一轮构建中的所有 `generate-outputs` 钩子读取同一份上游编译快照。若两个步骤存在先后依赖，应放在同一个脚本里顺序执行。需要列举已声明静态资源时，在 Nu 中调用 `use tola get-assets`（支持 `--module`、`--include`、`--exclude`）。

= `after-publish` <after-publish>

`(get-hook).input-dir` 指向刚写完的发布目录，该阶段不能向站点添加新文件。`tola build` 会等待其完成；若出错，命令返回失败但保留刚写好的发布目录。在 `tola dev` 下显式设置 `dev = "run"` 时，它会异步运行而不阻塞浏览器刷新。

= 复用与缓存 <dev-reuse>

生产构建始终运行全部启用的钩子；在 `tola dev` 下，每条钩子按 `dev` 设置（`"run"`、`"reuse"`、`"skip"`）工作：

- Tola 会自动监听 `nu` 入口脚本，钩子读取的其他文件需声明在 `rerun-on = { include = [...], exclude = [...] }` 中。模块钩子匹配消费站点文件时使用 `{ project = "content/**/*.typ" }`（通配模式默认跳过 `.git`/`.jj`，需要监听时显式写出）。
- `before-build`（要求 `generates` 非空）和 `generate-outputs` 均支持 `dev = "reuse"`。在同一次 `tola dev` 会话内，只要追踪输入、配置与产物未变，Tola 会跳过重跑并沿用上次诊断。依赖时间、网络或环境变量的钩子保持 `"run"`；需要强制重跑时加 `tola dev --no-reuse`。
- 读取全站 HTML 快照的重型后处理（如 Pagefind 索引）在修改任意页面时都会触发上游变化，可在模块选项中设为 `dev = "skip"`（如本站 `[options.search]`），在 `tola build` 与 `tola preview` 中照常生成。
- 需要跨多次构建缓存中间结果时，将缓存保存在 `(get-hook).cache-dir`（一次性临时文件放 `temp-dir`），并调用 `get-hook --rerun-on-digest` 将追踪输入摘要混入缓存键（含不可追踪路径时返回 `null`）。

= 外部程序 <diagnostics>

`argv` 外部程序可调用 `"$TOLA_EXECUTABLE" nu @tola-scripts/context --json` 读取调用上下文（路径、阶段、模块选项与 `reportPath`）。

Nu 钩子与模块命令通过 `use tola diagnostic` 构造条目并调用 `diagnostic submit` 上报警告或错误（每次调用至多提交一批，钩子与模块命令中省略 `location`；存在 `error` 级条目会在脚本退出后令本次构建失败）：

```nu
use tola diagnostic

def main [] {
  [
    (diagnostic make "部分条目缺少 summary 字段"
      --severity warning
      --code missing-summary
      --hints ["在对应条目的元数据中补充 summary。"])
  ] | diagnostic submit
}
```

外部程序则在退出前向 `reportPath` 写入版本 1 的 JSON 诊断报告。

#callout(kind: "tip", title: "参考本站配置")[
  本仓库的 `config/reference.toml` 与 `theme/tola-module.toml` 包含 `before-build`、`generate-outputs`、`dev = "reuse"` 与 `{ option = "search.dev" }` 的完整示例。
]
