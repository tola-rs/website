#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout

#tola-meta((
  title: "自定义校验",
  description: "使用 @tola/diagnostic 的 report() 在 Typst 编译期检查元数据、正文无障碍属性与写作规范，并定位到源文件。",
  order: 440,
))

#title()

除内置的断链、锚点与 Schema 校验外，在 Typst 求值期间调用 `@tola/diagnostic:0.0.0` 的 `report(...)` 可上报自定义规则检查结果。与 `panic(...)` 不同，`report(...)` 不会中断求值，可以一次把整座站点所有违规处全部收集出来。

= 检查元数据 <check-metadata>

在页面选择或渲染阶段检查跨字段约束或写作规范（例如摘要长度、缺失翻译、文章缺少标签）：

```typst
#import "@tola/diagnostic:0.0.0": report

#let check-page-meta(page) = {
  let desc = page.meta.description
  if desc == "" {
    report(
      "页面「" + page.meta.title + "」缺少 description。",
      severity: "warning",
      code: "site.missing-description",
      at: none,
      hints: ("在 " + page.path + " 的 `tola-meta` 中补充简介，用于 SEO 与索引卡片。",),
    )
  } else if desc.clusters().len() > 120 {
    report(
      "页面「" + page.meta.title + "」的 description 超过 120 字。",
      severity: "info",
      code: "site.long-description",
      at: none,
    )
  }
}
```

`severity` 支持 `"error"`、`"warning"`（默认）、`"info"` 和 `"hint"`。只要出现任意 `"error"` 级别诊断，求值结束后 `tola check` 与 `tola build` 就会返回失败；其余级别只展示提示，不阻断构建。

= 定位元素 <check-content>

在正文作用域的 `show` 规则里调用 `report(...)` 并传入 `at: el`，诊断位置会直接指向源文件中对应元素的行列号。例如检查图片是否缺少 `alt`、或禁止正文里出现明文 `http://` 外链：

```typst
#import "@tola/diagnostic:0.0.0": report

#let lint-content(body) = {
  show image: img => {
    if img.alt == none or img.alt.trim() == "" {
      report(
        "图片缺少 alt 描述。",
        severity: "warning",
        code: "site.image-alt",
        at: img,
        hints: ("补充 `image(..., alt: \"...\")` 以满足无障碍与搜索要求。",),
      )
    }
    img
  }

  show link: it => {
    if type(it.dest) == str and it.dest.starts-with("http://") {
      report(
        "外链使用了不安全的 http:// 协议：" + it.dest,
        severity: "warning",
        code: "site.insecure-link",
        at: it,
        hints: ("优先改为 https://。",),
      )
    }
    it
  }

  body
}
```

如果一条规则涉及两个位置的冲突（例如重复定义的术语或自定义编号），可以通过 `related` 附加关联位置：

```typst
#report(
  "重复定义术语 key",
  severity: "error",
  code: "site.duplicate-term",
  at: second-el,
  related: ((message: "首次定义在此处", at: first-el),),
)
```

= 规则码 <severity-config>

给自定义规则分配稳定的 `code`（例如 `"site.image-alt"`）后，终端输出更清晰，CI 中可配合 `tola check --json --pretty` 按规则码统计或过滤诊断。

关于在 Nu 钩子和外部脚本中提交结构化诊断的做法，见 #link("/docs/extend/hooks/")[构建钩子]；`report(...)` 的完整参数签名见 #link("/docs/reference/packages/diagnostic/")[`@tola/diagnostic`]。

#callout(title: "report() 与 Schema 校验的分工")[
  字段缺失、类型错误和格式约束（如日期、URL）优先写在 `@tola/schema` 里，由 `parse-sources` 拦截；需要遍历正文元素、跨页比较，或者只想发警告而不阻断本地预览的规则，交给 `report(...)`。
]
