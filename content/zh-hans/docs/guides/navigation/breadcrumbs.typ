#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "目录树与面包屑",
  description: "按路径分段建立多级文档树、支持无索引页的虚拟目录分组，校验同级排序并渲染侧边栏与面包屑。",
  order: 120,
))

#title()

文档站和知识库往往有两到三层目录，而且很多中间目录（如 `content/docs/guides/navigation/`）并不需要单独的 `index.typ` 索引页。按 `route-segments` 构造一棵统一的节点树后，侧边栏、面包屑和深度优先阅读顺序可以全部从同一棵树派生。

= 树形查询 <collection-tree>

如果每个中间层级都有对应页面，不需要自己维护父子映射表，直接给每个页面准备 `key` 和 `parent` 字段，交给 `@tola/collection:0.0.0` 查询即可：

```typst
#import "@tola/address:0.0.0": join-route, output-url
#import "@tola/collection:0.0.0": children, lineage

// 为每个页面派生逻辑键与父键
#let attach-parent(page) = {
  let parent = if page.segments.len() <= 1 {
    none
  } else {
    join-route(page.segments.slice(0, -1))
  }
  (..page, parent: parent)
}

#let tree-pages = docs.map(attach-parent)

// 面包屑：根到当前页（含自身）
#let crumbs = lineage(
  tree-pages,
  page.key,
  key: item => item.key,
  parent: item => item.parent,
)

#html.nav(aria-label: "面包屑")[
  #crumbs.map(item => link(output-url(item.output), item.meta.title)).join([ / ])
]
```

`@tola/collection` 提供的树遍历函数包括：

- `children(members, of, parent:, key:)`：直接子节点。
- `descendants(members, of, parent:, key:)`：前序遍历的全部后代。
- `ancestors(members, at, parent:, key:)`：从根到直接父节点（不含自身）。
- `lineage(members, at, parent:, key:)`：从根到自身，适合渲染面包屑。
- `siblings(members, at, parent:, key:)`：同一父节点下的其余兄弟节点。

= 虚拟分组 <virtual-folders>

真实文档目录经常出现"文件夹下只有子文档、没有 `index.typ`"的情况。此时 `lineage` 会因为找不到中间父节点而提前断链。做法是先补全每个页面所有前缀路径对应的虚拟节点（`page: none`），再按 `parent` 分组并排序：

```typst
#import "@tola/address:0.0.0": join-route
#import "@tola/collection:0.0.0": group-by, index-by

#let group-titles = (
  "/docs/start/": "开始使用",
  "/docs/guides/": "建站指南",
  "/docs/guides/navigation/": "页面与导航",
)

#let build-doc-nodes(docs) = {
  let by-key = index-by(docs, key: p => p.key)
  let nodes = (:)

  for page in docs {
    for depth in range(1, page.segments.len() + 1) {
      let segs = page.segments.slice(0, depth)
      let key = join-route(segs)
      if key in nodes { continue }
      let target = by-key.at(key, default: none)
      let title = if target != none {
        target.meta.title
      } else {
        group-titles.at(key, default: segs.last())
      }
      let parent = if depth == 1 { none } else { join-route(segs.slice(0, -1)) }
      nodes.insert(key, (key: key, page: target, title: title, parent: parent))
    }
  }
  nodes.values()
}
```

虚拟分组没有自己的 `order` 字段，排序时可以取其后代页面中最小的 `order` 作为组权重，使分组顺序由子页面的 `order` 区间自然决定：

```typst
#let build-tree(docs, root: "/docs/") = {
  let nodes = build-doc-nodes(docs)
  let by-key = index-by(nodes, key: n => n.key)
  let by-parent = group-by(nodes.filter(n => n.parent != none), key: n => n.parent)

  let min-order(prefix) = {
    let orders = docs
      .filter(p => p.key.starts-with(prefix) and p.meta.order != none)
      .map(p => p.meta.order)
    if orders.len() == 0 { 999999 } else { calc.min(..orders) }
  }

  let children-map = (:)
  for key in by-key.keys() {
    let kids = by-parent.at(key, default: ()).sorted(key: n => {
      let ord = if n.page != none { n.page.meta.order } else { min-order(n.key) }
      (ord, n.key)
    })
    children-map.insert(key, kids)
  }
  (root: root, nodes: by-key, children: children-map)
}
```

= 折叠侧边栏 <collapsible-sidebar>

用原生 `<details>` 与 `<summary>` 递归渲染任意深度的侧边栏：一级分组默认展开，二级分组只在包含当前页面时自动展开，无需 JavaScript 即可工作。

```typst
#import "@tola/address:0.0.0": output-url

#let render-sidebar(tree, current-key) = {
  let render-node(node, top-level: false) = {
    let kids = tree.children.at(node.key, default: ())
    if kids.len() == 0 {
      if node.page == none { return none }
      let attrs = (href: output-url(node.page.output))
      if node.key == current-key { attrs.insert("aria-current", "page") }
      return html.li(html.a(..attrs, node.title))
    }

    let contains-current = current-key != none and (
      current-key == node.key or current-key.starts-with(node.key)
    )
    let details-attrs = (class: "nav-group")
    if top-level or contains-current { details-attrs.insert("open", "") }

    html.li[
      #html.elem("details", attrs: details-attrs)[
        #html.summary(node.title)
        #html.ul[
          #if node.page != none {
            let attrs = (href: output-url(node.page.output))
            if node.key == current-key { attrs.insert("aria-current", "page") }
            html.li(html.a(..attrs, "概览"))
          }
          #for child in kids { render-node(child) }
        ]
      ]
    ]
  }

  let top-groups = tree.children.at(tree.root, default: ())
  html.aside(class: "sidebar")[
    #html.nav(aria-label: "文档导航")[
      #html.ul[
        #for group in top-groups { render-node(group, top-level: true) }
      ]
    ]
  ]
}
```

= 面包屑 <breadcrumbs-virtual>

沿 `node.parent` 向上回溯到根节点即可得到面包屑链。遇到虚拟分组（`node.page == none`）时渲染纯文本 `<span>`，遇到真实页面时渲染链接，当前页标注 `aria-current="page"`：

```typst
#let trail(tree, key) = {
  let node = tree.nodes.at(key, default: none)
  if node == none { return () }
  let chain = (node,)
  while node.parent != none {
    node = tree.nodes.at(node.parent)
    chain.push(node)
  }
  chain.rev()
}

#let render-breadcrumbs(tree, current-key) = {
  let chain = trail(tree, current-key)
  if chain.len() <= 1 { return }

  html.nav(aria-label: "面包屑", class: "breadcrumbs")[
    #html.ol[
      #for item in chain {
        html.li({
          if item.key == current-key {
            html.span(aria-current: "page", item.title)
          } else if item.page != none {
            html.a(href: output-url(item.page.output), item.title)
          } else {
            html.span(item.title)
          }
        })
      }
    ]
  ]
}
```

= 同级排序校验 <validate-sibling-orders>

多人协作维护文档时，容易在同一目录下写出相同的 `order` 值。建好 `tree.children` 后，可以用 `@tola/schema` 的 `check` 与 `issue` 构造一条自定义校验规则传给 `parse-sources`，一旦同级冲突就在构建阶段直接报到对应的源文件上：

```typst
#import "@tola/collection:0.0.0": group-by
#import "@tola/schema:0.0.0" as s
#import "@tola/source:0.0.0": parse-sources

#let check-sibling-orders(tree, docs) = {
  let conflicts = (:)
  for (parent, kids) in tree.children {
    let ordered = kids.filter(n => n.page != none and n.page.meta.order != none)
    for (ord, dupes) in group-by(ordered, key: n => str(n.page.meta.order)) {
      if dupes.len() < 2 { continue }
      let first = dupes.first().page
      let notes = dupes.slice(1).map(n => "与 " + n.page.path + " 重复")
      conflicts.insert(first.path, (
        s.issue("同级目录 " + parent + " 中存在重复 order " + ord, path: ("order",), notes: notes),
      ))
    }
  }
  let _ = parse-sources(docs, doc => s.check(dictionary, _ => conflicts.at(doc.path, default: ())))
}
```

#callout(title: "参考本站实现")[
  本仓库的 `theme/site/tree.typ`、`theme/site/docs.typ` 和 `theme/schemas/docs.typ` 采用的正是这套模型，同时从 `tree` 直接产出深度优先的 `reading-order` 供上下篇导航使用。
]
