# Development

## Recipes

Run the checks with [just](https://github.com/casey/just) on Linux or Windows:

| Recipe | Checks |
| --- | --- |
| `just format` | Format Lua files with StyLua. |
| `just check-format` | Check Lua formatting without writing files. |
| `just lint` | Lint Lua files with Luacheck. |
| `just test` | Offline Lua suites and the startup smoke test. |
| `just live` | Real plugins and tools. These suites need network and the tools that CI installs. |
| `just schema` | Generated schema, schema contracts and saved settings. |

Install StyLua 2.6.0 for the formatting recipes. Install Luacheck for `just lint`.

The `dev` module installs [telemetry.lua](https://github.com/Orbit-Lua/telemetry.lua) through Lazy. When its checkout exists, the recipes report through it.

`just test terminal` runs only the suites whose path contains `terminal`. Each suite runs in its own Neovim process with private XDG directories. A missing tool fails its suite.

`just live luadoc` checks Lua type resolution and completion with locked plugins.
Install `lua-language-server` on `PATH` before running it locally.

## Schema

Module settings are LuaDoc annotations in each module's `init.lua`. After you change them, regenerate the schema:

```sh
nvim --headless -u NONE -l scripts/generate_schema.lua
```

Do not edit `settings.schema.json` by hand. Read [architecture](architecture.md) before you change module boundaries.

## Continuous integration

- `validate.yml` runs `just check-format`, `just schema`, `just test` and `just live luadoc` on Linux and Windows.
- Validation runs on pushes, pull requests and a daily schedule on `main`.
- Live suites check out each plugin at its `lazy-lock.json` commit.
- `live-upstream.yml` installs pinned tools and runs `just live` on Linux.
- It runs on manual dispatch and on pushes or pull requests that change `lazy-lock.json` or live tests.
- `schema-preview.yml` prints the generated schema on pull requests that change module settings. It writes no file.
- `release.yml` validates version tags before publishing. Releases do not run live suites.
- `delete-merged-branch.yml` deletes the source branch of a merged pull request of this repository.

## Media

The README GIF and screenshots come from [the demo recorder](assets/demo/README.md).
Record them again when a change alters what they show.
