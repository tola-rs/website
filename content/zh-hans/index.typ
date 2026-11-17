#import "@tola/source:0.0.0": tola-meta
#import "@tola/module:0.0.0": get-module
#import "@tola/site:0.0.0": site
#import "@tola-modules/docs:0.0.0": home-capabilities, home-features, home-hero, logo-url

#let (repository, versions) = get-module("docs").options
#let license = site.options.license
#let title = "你的整个站点就是一个 Typst 程序"

#tola-meta((
  title: title,
  layout: "landing",
  description: "基于 Typst 的静态站点生成器。用同一种语言组织页面、模板、资源与发布。",
))

#home-hero(
  [你的整个站点 \ #html.span(class: "home-title-accent")[就是一个 Typst 程序]],
  "基于 Typst 的静态站点生成器",
  (href: "/docs/", label: "阅读文档"),
  (href: repository, label: "在 GitHub 查看"),
  [v#versions.tola · #license.name 许可 · #link("/docs/start/installation/")[其他安装方式]],
  logo-url(),
  command: (
    unix: "curl -fsSL https://tola.build/install.sh | sh",
    windows: "irm https://tola.build/install.ps1 | iex",
  ),
)

#home-capabilities("Typst 的表达能力", (
  (
    icon: "file-pen-line",
    title: "正文与模板",
    body: [正文、模板和组件共用一种语言，通过函数、数据和样式规则复用结构。],
  ),
  (
    icon: "square-function",
    title: "数学与图表",
    body: [在正文里直接写数学公式，用 Typst 绘图包画图表与交换图。],
  ),
  (
    icon: "file-output",
    title: "一份内容，多种输出",
    body: [同一份源文件同时输出网页与 PDF，或编排进多个页面。],
  ),
  (
    icon: "blocks",
    title: "单文件与包生态",
    body: [单个可执行文件开箱即用，并支持 Typst 社区包。],
  ),
))

#home-features(
  "面向静态站点的扩展",
  (
    (
      icon: "package",
      title: "模块与主题",
      body: [引入社区主题与组件，或打包自己的模块分享给他人。],
      link: "使用模块",
      href: "/docs/extend/modules/",
    ),
    (
      icon: "plug",
      title: "构建钩子",
      body: [在编译前、构建中或发布后接入自定义脚本和外部工具。],
      link: "构建钩子",
      href: "/docs/extend/hooks/",
    ),
    (
      icon: "notebook-tabs",
      title: "内容与导航",
      body: [编写模板与组件，生成目录树、面包屑、页内目录、上下篇、分页和反向链接。],
      link: "布局模板",
      href: "/docs/guides/navigation/layouts/",
    ),
    (
      icon: "images",
      title: "图片、图标与代码",
      body: [构建时缩放和转换图片，支持深浅色代码高亮，内置可定制的图标集。],
      link: "静态资源",
      href: "/docs/guides/frontend/assets-and-images/",
    ),
    (
      icon: "list-checks",
      title: "元数据与校验",
      body: [校验页面元数据、站内链接、资源与锚点，支持自定义检查规则。],
      link: "自定义校验",
      href: "/docs/guides/publishing/diagnostics/",
    ),
    (
      icon: "square-code",
      title: "预览与编辑器",
      body: [保存后自动重建并热更新，提供补全、悬停文档、跳转定义和实时诊断。],
      link: "命令行",
      href: "/docs/start/workflow/",
    ),
    (
      icon: "rss",
      title: "订阅与分享",
      body: [生成社交分享元标签、RSS / Atom 订阅源和站点地图，支持自定义 404 与重定向。],
      link: "SEO 与订阅源",
      href: "/docs/guides/publishing/seo-and-feeds/",
    ),
    (
      icon: "lock",
      title: "离线与可复现",
      body: [锁定并打包远程主题、依赖包和图标集，支持离线和纯环境构建。],
      link: "部署",
      href: "/docs/guides/publishing/deploy/",
    ),
  ),
  (),
)
