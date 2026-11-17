#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "404 与重定向",
  description: "生成自定义 404.html 页面、在改目录时用静态重定向页或托管平台规则保留旧链接。",
  order: 430,
))

#title()

调整目录结构、重命名文章或输入错误路径时，需要两类兜底页面：根目录的 `404.html`，以及把旧地址导向新地址的重定向规则。

= 404 页面 <not-found>

大部分静态托管平台（GitHub Pages、Cloudflare Pages、Netlify、Nginx）会在找不到路径时返回站点根目录的 `404.html`。在 `site.typ` 里单独输出这份文档：

```typst
#import "@tola/address:0.0.0": output-url

#document("404.html", format: "html", title: "找不到页面")[
  #html.elem("html", attrs: (lang: "zh-Hans", "data-pagefind-ignore": "all"))[
    #html.head[
      #html.meta(charset: "utf-8")
      #html.meta(name: "viewport", content: "width=device-width, initial-scale=1")
      #html.meta(name: "robots", content: "noindex")
      #html.title[找不到页面]
    ]
    #html.body[
      #html.main[
        #html.h1[找不到页面]
        #html.p[当前地址不存在或已迁移。]
        #html.p[#html.a(href: output-url("index.html"))[返回首页]]
      ]
    ]
  ]
]
```

`404.html` 单独生成而不混入 `pages` 列表，可以自然避开侧边栏、上下篇、RSS 和 `sitemap.xml`；同时加上 `robots: noindex` 与 `data-pagefind-ignore="all"`，避免搜索引擎或站内搜索收录错误页。

站点部署在非根 `site.base-path` 时，404 页面里的样式表、脚本和首页链接同样必须用 `asset-url(...)` 与 `output-url(...)` 生成绝对路径（不要写相对路径 `./styles.css`，否则访问 `/a/b/c` 触发 404 时相对路径会解析出错）。

= 静态重定向 <static-redirects>

文章迁移路径后，可以在新文章的元数据中记录旧路径列表 `aliases`：

```typst
#tola-meta((
  title: "布局与模板",
  aliases: ("/docs/guides/layouts-and-navigation/",),
))
```

在 `site.typ` 中遍历每篇页面的 `aliases`，为每个旧地址生成一份轻量跳转页：

```typst
#import "@tola/address:0.0.0": output-of, output-url
#import "@tola/site:0.0.0": site

#let redirect-page(from-route, target-output) = {
  let target-url = output-url(target-output)
  let canonical-url = if site.origin != none {
    output-url(target-output, origin: site.origin)
  } else {
    target-url
  }

  document(output-of(from-route), format: "html", title: "页面已迁移")[
    #html.elem("html", attrs: (lang: "zh-Hans", "data-pagefind-ignore": "all"))[
      #html.head[
        #html.meta(charset: "utf-8")
        #html.meta(name: "robots", content: "noindex")
        #html.link(rel: "canonical", href: canonical-url)
        #html.elem("meta", attrs: ("http-equiv": "refresh", content: "0; url=" + target-url))
        #html.title[页面已迁移]
      ]
      #html.body[
        #html.p[
          页面已迁移至 #html.a(href: target-url, target-url)。
        ]
      ]
    ]
  ]
}

#for page in pages {
  for old-route in page.meta.at("aliases", default: ()) {
    redirect-page(old-route, page.output)
  }
}
```

这种方式不依赖托管平台特性，在 GitHub Pages 和本地 `tola preview` 下都能生效，且因为通过 `document(output-of(old-route), ...)` 生成，如果某个旧路径和现有真实页面发生冲突，Tola 会在构建时直接报错拦截。

= 平台重定向 <host-redirects>

如果托管在支持 HTTP 301 重定向的平台（如 Cloudflare Pages、Netlify），可以复用同一份 `aliases` 元数据，在顶层用 `asset(...)` 生成 `_redirects` 文件，省去客户端跳转：

```typst
#import "@tola/address:0.0.0": output-url, route-url

#let redirect-lines = ()
#for page in pages {
  for old-route in page.meta.at("aliases", default: ()) {
    redirect-lines.push(route-url(old-route) + " " + output-url(page.output) + " 301")
  }
}

#if redirect-lines.len() > 0 {
  asset("_redirects", redirect-lines.join("\n") + "\n")
}
```

#callout(title: "不要在重定向页保留旧链接引用")[
  `aliases` 只用于兼容外部书签和搜索引擎旧收录；站点内部的链接应直接改向新地址，不要长期依赖重定向页做站内跳转。
]
