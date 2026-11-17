#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "上下篇与分页",
  description: "用 @tola/collection 的 adjacent、window 与目录树阅读顺序生成上下篇导航，并按页切片输出多页博客列表。",
  order: 130,
))

#title()

上下篇链接和列表分页都建立在有序页面列表之上。文档站通常按目录树的深度优先顺序决定阅读顺序，博客则按发布日期倒序排列后再切片分页。

= 按列表排序 <linear-neighbors>

对于博客文章等扁平列表，先按 `(published, id)` 排好序，再调用 `@tola/collection:0.0.0` 的 `adjacent` 取出前一篇和后一篇：

```typst
#import "@tola/address:0.0.0": output-url
#import "@tola/collection:0.0.0": adjacent

#let ordered-posts = posts.sorted(key: p => (p.meta.published.rfc3339, p.id)).rev()

#let post-neighbors(page) = {
  let pair = adjacent(ordered-posts, page.output, key: item => item.output)
  if pair == none { return }

  html.nav(aria-label: "上下篇", class: "neighbors")[
    #if "prev" in pair {
      html.a(href: output-url(pair.prev.output), class: "prev")[
        较新一篇：#pair.prev.meta.title
      ]
    }
    #if "next" in pair {
      html.a(href: output-url(pair.next.output), class: "next")[
        较早一篇：#pair.next.meta.title
      ]
    }
  ]
}
```

`adjacent` 找不到目标键时返回 `none`；处于首尾两端时只省略不存在的 `prev` 或 `next` 字段，因此用 `"prev" in pair` 和 `"next" in pair` 判断即可。

若想在文章底部展示“同系列附近 5 篇”而不是只展示前后各一篇，可以换成 `window`：

```typst
#import "@tola/collection:0.0.0": window

#let nearby = window(ordered-posts, page.output, key: p => p.output, before: 2, after: 2)
```

= 按目录树排序 <tree-reading-order>

多级文档站的上下篇应该和侧边栏展开顺序完全一致，而不是按文件名或全局 `order` 排序。做法是对 #link("/docs/guides/navigation/breadcrumbs/")[目录树与面包屑] 构造出的树做一次前序遍历，收集所有非虚拟节点形成 `reading-order`，再对其调用 `adjacent`：

```typst
#let collect-pages(tree, key) = {
  let found = ()
  let node = tree.nodes.at(key)
  if node.page != none { found.push(node.page) }
  for child in tree.children.at(key, default: ()) {
    found += collect-pages(tree, child.key)
  }
  found
}

#let reading-order = collect-pages(doc-tree, "/docs/")
```

如果文档站把参考手册和正文放在同一棵树里，但不想让指南最后一页的“下一篇”跳进几十页的自动生成 API 参考，可以在传给 `adjacent` 前按路径前缀拆分序列，只在各自子序列内计算相邻页。

= 分页 <pagination>

Tola 允许在入口程序中任意循环调用 `document(...)`，因此分页不需要专门的配置项：将排序后的文章数组按每页条数切片，第 1 页发布到 `/blog/`，第 2 页起发布到 `/blog/page/2/`、`/blog/page/3/`。

```typst
#import "@tola/address:0.0.0": output-of, output-url

#let page-size = 10

#let blog-page-output(page-num) = {
  if page-num == 1 { output-of("/blog/") }
  else { output-of("/blog/page/" + str(page-num) + "/") }
}

#let chunk(items, size) = {
  if items.len() == 0 { return ((),) }
  let total = calc.ceil(items.len() / size)
  range(0, total).map(i => {
    let start = i * size
    let end = calc.min(start + size, items.len())
    items.slice(start, end)
  })
}

#let render-pager(current, total) = {
  if total <= 1 { return }
  html.nav(aria-label: "分页", class: "pagination")[
    #if current > 1 {
      html.a(href: output-url(blog-page-output(current - 1)), rel: "prev")[上一页]
    }
    #for n in range(1, total + 1) {
      let attrs = (href: output-url(blog-page-output(n)))
      if n == current { attrs.insert("aria-current", "page") }
      html.a(..attrs, str(n))
    }
    #if current < total {
      html.a(href: output-url(blog-page-output(current + 1)), rel: "next")[下一页]
    }
  ]
}

#let slices = chunk(ordered-posts, page-size)
#let total-pages = slices.len()

#for (index, batch) in slices.enumerate() {
  let page-num = index + 1
  let title = if page-num == 1 { "博客" } else { "博客 - 第 " + str(page-num) + " 页" }
  let out = blog-page-output(page-num)

  document(out, format: "html", title: title)[
    #html.h1(title)
    #html.ul[
      #for post in batch {
        html.li[
          #html.a(href: output-url(post.output), post.meta.title)
          #html.time(datetime: post.meta.published.rfc3339, post.meta.published.text)
        ]
      }
    ]
    #render-pager(page-num, total-pages)
  ]
}
```

#callout(title: "空列表保护与 canonical 地址")[
  当站点还没有发布文章时，`chunk` 仍应返回一页空列表，保证 `/blog/` 路由不会 404。分页后的每一页都应指向自己的 `canonical` 地址（第 2 页指向 `/blog/page/2/`，不要全部指向 `/blog/`），同时在 `<head>` 或分页链接上保留 `rel="prev"` / `rel="next"`。
]
