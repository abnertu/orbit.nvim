# Development

## Recipes

Run the checks with [just](https://github.com/casey/just) on Linux or Windows:

| Recipe | Checks |
| --- | --- |
| `just format` | Format Lua files with StyLua. |
| `just check-format` | Check Lua formatting without writing files. |
| `just lint` | Lint Lua files with Luacheck. |
| `just check-files` | Lint Lua. Check format, lint and relative links of the other languages. |
| `just format-files` | Format the files that are not Lua. |
| `just check` | `check-format`, `check-files`, `schema` and `test`. |
| `just test` | Offline Lua suites and the startup smoke test. |
| `just live` | Real plugins and tools. These suites need network and the tools that CI installs. |
| `just schema` | Generated schema, schema contracts and saved settings. |

`scripts/stylua.lua` pins StyLua for the formatting recipes, and CI runs the same recipes. Its first run downloads the release with `curl` and unpacks it with `unzip`, or with `tar` on Windows. Install Luacheck for `just lint`.
`just check`, `just check-files` and `just format-files` need Nix, so they run on Linux only. `scripts/check-files.sh` pins their tools.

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

- `validate.yml` runs `just check-format`, `just schema`, `just test` and `just live luadoc` on Linux and Windows. It runs `scripts/check-files.sh` on Linux.
- Validation runs on pushes, pull requests and a daily schedule on `main`.
- Each run tests Neovim v0.12.5, the oldest supported release, and v0.13.0, the newest stable release.
- The daily schedule and manual dispatch also test Neovim nightly. A nightly failure fails that run.
- `.github/actions/install-neovim/action.yml` holds all Neovim pins and checksums. It checks nightly against the digest that the release publishes.
- When Neovim releases a new stable version, change the newest stable pin in that action, in `validate.yml` and in `live-upstream.yml`. Then update the versions in this list.
- Read the digests with `gh api repos/neovim/neovim/releases/tags/<tag> --jq '.assets[]|select(.name=="nvim-linux-x86_64.tar.gz" or .name=="nvim-win64.zip")|"\(.name) \(.digest)"'`.
- The install action tries a nightly install up to three times, 30 seconds apart. It tries a pinned version once.
- A nightly republish that takes longer than the retries still fails the run.
- GitHub disables scheduled workflows in a public repository after 60 days without repository activity. GitHub does not define that activity.
- While Validate is disabled, the nightly tests do not run. Nothing in this repository reports it until the next branch push.
- `restore-validate.yml` runs on each branch push. It enables a disabled Validate and starts a Validate run on that branch only.
- In a fork, `restore-validate.yml` does nothing.
- To stop Validate on purpose, disable `restore-validate.yml` first.
- After a period without pushes, read the state with `gh api repos/abnertu/orbit.nvim/actions/workflows/validate.yml --jq .state`. Enable it with `gh workflow enable validate.yml`.
- Live suites check out each plugin at its `lazy-lock.json` commit.
- `live-upstream.yml` installs pinned tools and runs `just live` on Linux, with Neovim v0.12.5 and v0.13.0.
- It runs on manual dispatch and on pushes or pull requests that change `lazy-lock.json`, live tests or the Neovim install action.
- `schema-preview.yml` prints the generated schema on pull requests that change module settings. It writes no file.
- `release.yml` validates version tags before publishing. Releases do not run live suites.
- `delete-merged-branch.yml` deletes the source branch of a merged pull request of this repository.

## Plugin lock

dotnet-cli.nvim needs a matching comet.nvim, and its `validate.yml` pins the Comet commit that it tests in `COMET_REVISION`. When you move dotnet-cli.nvim in `lazy-lock.json`, move comet.nvim to that commit in the same commit. An older Comet rejects options of a newer manager, and `:DotnetManager` then fails. Its `NVIM_DAP_REVISION` follows the nvim-dap commit in this lock instead. Run `just live dotnet_ui` after the move.

## Media

The README GIFs and stills come from [the demo recorder](assets/demo/README.md).
Record them again when a change alters what they show.
