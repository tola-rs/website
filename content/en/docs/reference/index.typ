#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": doc-cards

#tola-meta((
  title: "Reference",
  description: "Online reference hub, offline tola help lookup and JSON export, and tola skill guides.",
  order: 0,
))

#title()

The online reference pages are generated from `tola help --all --format json` so every config key, package signature, and script option matches the running binary.

#doc-cards((
  (
    icon: "sliders-horizontal",
    title: "Configuration",
    body: [All 19 `tola.toml` tables, fields, defaults, and examples.],
    href: "/docs/reference/config/",
  ),
  (
    icon: "package",
    title: "Built-in packages",
    body: [Function signatures, parameters, and methods across 17 `@tola/*` packages.],
    href: "/docs/reference/packages/",
  ),
  (
    icon: "terminal",
    title: "Built-in scripts",
    body: [Subcommands and options for `@tola-scripts/*` Nushell utilities.],
    href: "/docs/reference/scripts/",
  ),
))

= `tola help` <tola-help>

Read the complete reference offline from any directory:

#table(
  columns: (auto, 1fr),
  table.header([Target], [Command]),
  [Interactive browser & search],
  [`tola help -i` (`→` expand, `/` search, `Tab` switch results, `Enter` open, `q` back)],

  [CLI subcommand flags], [`tola build --help`],
  [Category index], [`tola help config` / `tola help package` / `tola help scripts`],
  [Single config section], [`tola help "[build]"`],
  [Package or exports], [`tola help "@tola/address" output-of output-url`],
  [Built-in script command], [`tola help "@tola-scripts/image" resize`],
)

= Export formats <export>

`tola help` exports terminal text (`--no-pager` to disable paging), Markdown, and structured JSON:

```sh
# Export one topic as Markdown
tola help --format markdown "@tola/image"

# Export the complete catalog (config + packages + scripts)
tola help --all --format json --pretty
```

This site builds its reference pages by calling `--all --format json` from `tools/export-reference.nu` in a `before-build` hook.

= `tola skill` <tola-skill>

`tola skill` organizes authoring and configuration guides by topic in the terminal or exports them to Markdown:

```sh
tola skill --list
tola skill site assets files
tola skill modules theme --all

# Export Markdown (creates directories automatically without overwriting existing files)
tola skill --all -o tola-skill.md
tola skill modules --all -o tola-modules.md
```

Modules that register guide commands accept the same section flags, such as `tola docs guide --list`.
