#import "@tola/source:0.0.0": tola-meta
#import "@tola-modules/docs:0.0.0": callout, code-group

#tola-meta((
  title: "Hooks",
  description: "Attach Nu scripts or external executables before compilation, during output assembly, and after publish, with dev reuse caching and diagnostics.",
  order: 20,
))

#title()

To compile CSS/JS, prepare external data, build search indexes, or upload build outputs, attach tasks under `[[hooks.<stage>]]`. Hooks run once per stage invocation and exit; Tola handles file watching and scheduling.

= Stages <stages>

```mermaid
flowchart LR
  accTitle: Build hook stages
  accDescr: before-build prepares inputs before discovery; generate-outputs reads the compiled snapshot to emit extra assets; after-publish runs once publish-dir is written.
  subgraph s1["1. Before build"]
    direction TB
    h1["before-build\nSite first → modules"]
  end
  subgraph s2["2. Compile & outputs"]
    direction TB
    b["Typst Bundle + [assets]"]
    h2["generate-outputs\nModules first → site"]
    b -->|inputDir| h2
  end
  subgraph s3["3. After publish"]
    direction TB
    p["Atomic write publish-dir"]
    h3["after-publish\nModules first → site"]
    p -->|inputDir| h3
  end
  h1 -->|generates| b
  h2 -->|outputs| p
```

#table(
  columns: (auto, 1fr, auto, auto, auto),
  table.header([Stage], [Purpose], [`build`], [`check`/`preview`], [`dev` default]),
  [`before-build`],
  [Emit `.typ` sources, data files, or asset inputs before source discovery],
  [Runs],
  [Runs],
  [`"run"`],

  [`generate-outputs`], [Inspect compiled pages and assets to emit derived published files], [Runs], [Runs], [`"run"`],
  [`after-publish`], [Inspect the written publish directory (deploy, verify, notify)], [Runs], [Skipped], [`"skip"`],
)

Module packaging adds a separate release-time `before-pack` stage (see #link("/docs/extend/authoring-modules/")[Authoring modules]). `tola query`, `tola nu`, `tola inspect`, and `tola vendor` do not run build hooks.

= Execution order <declaration>

Each hook requires `name` and exactly one of `nu = "path/to/script.nu"` (with optional `args`) or `argv = ["tool", ...]`. `argv` spawns directly without a shell, globs, or env expansion. The working directory is the site root, while `nu` paths resolve relative to the declaring site or module.

Hooks are enabled by default; disable with `enable = false` or bind to a boolean option with `enabled-by = "search.enabled"` (site hooks read top-level `[options]`; module hooks read merged module options; quote dotted keys such as `'"search.enable"'`).

Within one site or module instance, hooks run in ascending `order` (default `0`). Hooks sharing an `order` run concurrently unless `[build].par-hooks = false`, capped by `[build].hook-jobs`. Run `tola inspect config --mode dev` to verify order and reuse state.

= `before-build` <before-build>

Use `before-build` to produce files outside `publish-dir` for Typst or `[assets]`, listing every emitted path in `generates`. For instance, aggregate JSON under `data/` and read it with `json(...)` in Typst:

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
      label: "site.typ",
      body: [```typst
      #let stats = json("/generated/stats.json")
      Found #stats.files data files.
      ```],
    ),
  ),
  label: "Generating and reading data in before-build",
)

Paths in `generates` resolve relative to the site root and must all exist when the hook exits. Generated files are not published automatically—declare them in `[assets]` if clients need them, or write `.typ` files into `content-dir` for source discovery.

= `generate-outputs` <generate-outputs>

During `generate-outputs`, `(get-hook).input-dir` is a read-only snapshot of compiled pages and assets, and `(get-hook).output-dir` is a fresh staging directory for writing every path declared in `outputs`:

```toml
# Module tola-module.toml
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

`outputs` accepts `{ file = "..." }` or `{ tree = "..." }` (relative to the publish root, without `base-path`). Every declared target must be written, undeclared files are rejected, and outputs cannot collide with pages or other hooks. Link hook outputs in Typst with `output-url(...)`; unlike `[assets]`, they are not minified or cache-busted.

All `generate-outputs` hooks in one build read the same upstream snapshot; combine sequential steps into one script. Call `use tola get-assets` in Nu (`--module`, `--include`, `--exclude`) to inspect declared static assets.

= `after-publish` <after-publish>

`(get-hook).input-dir` points to the written publish directory and cannot add files to the site. `tola build` waits for completion; if an `after-publish` hook fails, the command exits non-zero while leaving the written `publish-dir` in place. When explicitly set to `dev = "run"`, it runs asynchronously without delaying browser reloads.

= Reuse & caching <dev-reuse>

Production builds always run enabled hooks; during `tola dev`, each hook obeys `dev` (`"run"`, `"reuse"`, or `"skip"`):

- Tola watches `nu` entry scripts automatically; list additional inputs in `rerun-on = { include = [...], exclude = [...] }`. Module hooks targeting site files use `{ project = "content/**/*.typ" }` (globs skip `.git`/`.jj` unless included explicitly).
- Both `before-build` (with non-empty `generates`) and `generate-outputs` support `dev = "reuse"`. Within a single `tola dev` session, Tola skips reruns and replays prior diagnostics while watched inputs, config, and outputs remain unchanged. Keep time-, network-, or env-dependent hooks on `"run"`, or pass `tola dev --no-reuse` to force reruns.
- Heavy whole-site post-processors (such as Pagefind) re-trigger on every page edit; set `dev = "skip"` (as in `[options.search]` in this repository) so `tola build` and `tola preview` still run them.
- Persist cross-build caches in `(get-hook).cache-dir` (disposable scratch in `temp-dir`) keyed by `get-hook --rerun-on-digest` (`null` if an input path cannot be hashed).

= External programs <diagnostics>

`argv` executables can read call context (paths, stage, module options, and `reportPath`) by running `"$TOLA_EXECUTABLE" nu @tola-scripts/context --json`.

Nu hooks and module commands submit warnings or errors via `use tola diagnostic` and `diagnostic submit` (one batch per invocation; omit `location` in hooks and commands; any `error` fails the build after the script exits):

```nu
use tola diagnostic

def main [] {
  [
    (diagnostic make "Some entries lack a summary field"
      --severity warning
      --code missing-summary
      --hints ["Add `summary` to those entries."])
  ] | diagnostic submit
}
```

External `argv` executables write a version-1 JSON diagnostic report to `reportPath` before exiting.

#callout(title: "Examples in this repository")[
  See `config/reference.toml` and `theme/tola-module.toml` in this repository for `before-build`, `generate-outputs`, `dev = "reuse"`, and `{ option = "search.dev" }`.
]
