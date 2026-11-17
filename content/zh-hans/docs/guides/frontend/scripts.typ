#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "前端脚本",
  description: "按体积与复杂度管理静态站点 JavaScript：直接发布 ES Module、内联首屏脚本，或通过构建钩子打包 TypeScript。",
  order: 340,
))

#title()

Tola 不内置 JavaScript 打包器。站点脚本按复杂度分三种处理方式：少量交互直接发布原生 ES Module，首屏防闪烁逻辑直接内联，较大规模的 TypeScript 交给 `before-build` 和 `generate-outputs` 钩子打包发布。

= 静态 ES Module <static-esm>

现代浏览器原生支持 ES Module，几十行级别的交互（代码块复制按钮、目录滚动高亮、弹窗切换）不需要引入 Node.js 或构建工具。直接把 `.js` 放到 `[assets]`，在模板里用 `type: "module"` 引入：

```toml
[assets]
cache-busting = true
trees = [{ source = "static/scripts", url-prefix = "/scripts" }]
```

```typst
#import "@tola/address:0.0.0": asset-url

#html.script("", type: "module", src: asset-url("/scripts/copy-code.js"))
```

`type="module"` 默认延迟执行（等价于 `defer`），不会阻塞 HTML 解析，且天然隔离顶层作用域。

= 内联首屏脚本 <inline-script>

需要在浏览器首次绘制之前生效的极小脚本（例如读取 `localStorage` 设置暗色主题、恢复侧边栏折叠状态），如果做成外部文件会产生一次网络往返并导致页面闪烁。直接用 Typst 的 `read(...)` 把脚本读成字符串，放进 `html.script(...)` 内联输出：

```typst
#html.head[
  #html.script(read("/static/scripts/theme-init.js"))
  #html.link(rel: "stylesheet", href: asset-url("/styles/site.css"))
]
```

控制内联脚本只放必要逻辑（通常不到 1 KB），其余交互仍走外部脚本。

= 打包 TypeScript <bundle-ts>

当交互较多、希望使用 TypeScript 类型检查和依赖打包（例如 esbuild）时，用一对钩子分工：`before-build` 把编译好的 `.js` 写到 `generated/`（供需要内联的脚本通过 `read(...)` 读取），`generate-outputs` 把浏览器加载的 `.js` 发布到输出目录，并都设为 `dev = "reuse"`。

#code-group(
  (
    (
      label: "tola.toml",
      body: [```toml
      [[hooks.before-build]]
      name = "scripts-build"
      nu = "tools/scripts.nu"
      args = ["bundle"]
      dev = "reuse"
      rerun-on = { include = ["scripts-src", "package.json", "package-lock.json"] }
      generates = ["generated/scripts"]
      
      [[hooks.generate-outputs]]
      name = "scripts-publish"
      nu = "tools/scripts.nu"
      args = ["publish"]
      dev = "reuse"
      rerun-on = { include = ["generated/scripts"] }
      outputs = [{ tree = "scripts" }]
      ```],
    ),
    (
      label: "tools/scripts.nu",
      body: [```nu
      use tola get-hook
      
      def "main bundle" [] {
        let stage = ((get-hook).temp-dir | path join "scripts")
        let entries = (glob "scripts-src/*.ts" | sort)
        ^npx --no-install esbuild ...$entries --bundle --minify --format=iife --outdir=$stage
        mkdir generated/scripts
        for file in (glob ($stage | path join "*.js")) {
          let dest = ("generated/scripts" | path join ($file | path basename))
          if not (($dest | path exists) and (open --raw $file) == (open --raw $dest)) {
            mv --force $file $dest
          }
        }
      }
      
      def "main publish" [] {
        let dest = ((get-hook).output-dir | path join "scripts")
        mkdir $dest
        cp ...(glob "generated/scripts/*.js") $dest
      }
      ```],
    ),
  ),
  label: "打包并发布 TypeScript",
)

在模板里用 `output-url("scripts/app.js")` 引用 `generate-outputs` 发布的脚本。打包前先写进 `temp-dir` 并逐个比对内容再移动，可以让未改动的入口文件保持原时间戳，减少 `tola dev` 重载开销。

#callout(title: "不要在 JS 里硬编码根路径")[
  站点部署在子路径（如 `/my-docs/`）时，脚本里写死 `fetch("/search.json")` 会请求失败。把所有需要请求的地址在模板阶段用 `output-url(...)` 或 `asset-url(...)` 算好，通过 `data-*` 属性或 `<meta>` 传给前端读取。
]
