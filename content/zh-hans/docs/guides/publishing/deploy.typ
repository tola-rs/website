#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "部署",
  description: "上线前检查输出与子路径，用 tola.lock 与 tola vendor 支持离线可复现构建，并在 CI 与静态托管平台部署。",
  order: 420,
))

#title()

上线前按顺序核对源文件发现、站内链接与生产子路径，固定远程依赖，再将发布目录上传到静态托管平台。

= 发布前检查 <pre-deploy>

```sh
tola inspect sources
tola check --json --pretty
tola preview
```

如果某篇源文件未出现在构建结果里，先用 `tola inspect sources` 确认源是否被发现；若已发现但未输出，再检查入口或主题的过滤条件（例如 `draft: true`）。

`tola check` 会运行 `before-build` 和 `generate-outputs` 钩子，校验输出路径、站内链接、静态资源和页内锚点。带协议的绝对 URL（包括以 `site.origin` 开头的地址）视为外链，不做站内检查。

部署在子路径（例如 GitHub Pages 项目站 `https://user.github.io/my-docs/`）时，先在 `[site]` 配置真实的 `origin` 与 `base-path = "/my-docs/"`，然后运行 `tola preview`（或临时运行 `tola preview --base-path /my-docs/`）逐项检查导航、样式表、图片、搜索索引和 `404.html`。

= 依赖锁定 <lockfile>

站点引用的远程模块、Typst 社区包与远程图标集均记录在 `tola.lock` 中。将 `tola.lock` 提交进版本控制，能确保协作者和 CI 拉取完全一致的依赖。需要升级远程模块时，先预览再写入锁文件：

```sh
tola update <模块别名> --dry-run
tola update <模块别名>
```

= 输入隔离模式 <isolation>

#table(
  columns: (auto, 1fr),
  table.header([选项], [行为]),
  [`--locked`], [禁止修改 `tola.lock`，要求输入与锁文件完全一致；已锁定的远程依赖仍可联网下载。],
  [`--offline`], [禁止网络请求，只使用本地文件与宿主机缓存，缺少输入即失败。],
  [`--pure`], [只使用站点内文件、已 vendor 的依赖和 Tola 内置项，跳过宿主机缓存、全局包目录与系统字体。],
)

= 离线打包 <vendor>

要在无网环境或完全可复现的 CI 中运行 `tola build --pure`，配置 `[vendor]` 并执行打包：

```toml
[vendor]
path = "vendor"
```

```sh
tola vendor --dry-run
tola vendor
tola build --pure
```

后续更新锁文件后，运行 `tola vendor --refresh` 同步更新 `vendor/`。

#callout(kind: "warning", title: "vendor 的覆盖边界")[
  `tola vendor` 复制锁定的远程模块、Typst 包与远程图标集，但不包含编译字体。`--pure` 构建所需的编译字体须保存在站点目录或模块的 `[typst] fonts` 中。钩子调用的外部程序仍沿用其宿主机运行环境。
]

= 构建与托管 <hosting>

运行生产构建（加 `--json` 可保存构建报告）：

```sh
tola build
tola build --json --pretty > build-report.json
```

在 CI（如 GitHub Actions）中，推荐使用 `--locked`（或已 vendor 时使用 `--pure`）并在构建前跑一次格式检查：

```yaml
- name: Check and build site
  run: |
    tola fmt --check
    tola check --locked
    tola build --locked
```

将 `public/`（或 `[build].publish-dir`）内的文件上传到静态托管平台（GitHub Pages、Cloudflare Pages、Netlify、Nginx 等），并确认两项路由规则：目录路径映射到同目录下的 `index.html`，未匹配路径返回站点根目录的 `404.html`。

如果通过 `[[hooks.after-publish]]` 自动同步产物，该钩子在 `public/` 写入完成后执行；若上传失败，命令会返回错误，但磁盘上刚写好的发布目录不会回滚，可在构建 JSON 报告的 `published` 字段查看状态。
