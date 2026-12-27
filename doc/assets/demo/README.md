# Record the demo

[record.lua](record.lua) records the README GIFs and stills in a disposable session.
The session cannot read your Neovim configuration, your data or your home directory.
Each picture shows orbit.nvim at work on its own source tree.

| Asset | Tape | Story |
| --- | --- | --- |
| `doc/assets/demo.gif` | [demo.tape](demo.tape) | The dashboard, the file picker, a module with Git signs, the leader key groups and a terminal split. |
| `doc/assets/find.gif` | [find.tape](find.tape) | The file picker and the grep picker, each with its preview. |
| `doc/assets/code.gif` | [code.tape](code.tape) | The Lua language server: hover, completion with a live diagnostic, and go to definition. |
| `doc/assets/git.gif` | [git.tape](git.tape) | Git signs, hunk jumps, a hunk preview and the Git status picker. |
| `doc/assets/settings.gif` | [settings.tape](settings.tape) | Saved settings: a schema diagnostic, a rejected reload and an accepted reload. |
| `doc/assets/dashboard.png`, `keys.png`, `hangar.png` | [screenshots.tape](screenshots.tape) | The dashboard, the leader key groups and the Hangar tool view. |

## Record

The host needs Linux with user namespaces, Nix and Git.
It also needs Bash, `script` and `unshare` from util-linux, and `fc-match` from fontconfig.
One nixpkgs revision pins these tools:

- [VHS](https://github.com/charmbracelet/vhs), ffmpeg and the font.
- Neovim, `rg` and `fd`.
- Luacheck, the JSON language server and the Lua language server.
- `tree-sitter`, `gcc`, `curl` and `tar`, which install the parsers.

1. Commit the recorder and the tapes. Push the commit to `main`.

2. Run the recorder from the repository root:

   ```sh
   nix shell github:NixOS/nixpkgs/9166c1c574e359658c018c4a8a852ded7e553a18#{vhs,ffmpeg,neovim,ripgrep,fd,curl,gnutar,luajitPackages.luacheck,vscode-langservers-extracted,lua-language-server,tree-sitter,gcc} -c nvim -l doc/assets/demo/record.lua
   ```

3. Inspect the stills, and the first, the middle and the last frame of each GIF.

4. Commit the media. Write `Recorded from commit <sha>.` in the commit body, with the commit that the recorder printed.

Never run the recorder automatically. A run needs the network: it clones the plugins, downloads the Mason registry and fetches the parser sources.

| Option | Effect |
| --- | --- |
| `--out DIR` | Also copy the media, the tapes, the transcript and the status file to `DIR`. |
| `--rehearse` | Record a commit that is not on `origin/main` into `--out`. Publish nothing. |

## What a run does

1. It stops unless the worktree is clean and `HEAD` is an ancestor of `origin/main`.
2. It builds the pinned font and writes a fontconfig file that knows no other font.
3. It creates the session home in a new temporary directory.
4. It runs each tape in VHS, in this order: `screenshots`, `settings`, `demo`, `find`, `code`, `git`. ffmpeg reduces each GIF to 15 frames each second and 128 colors.
5. It runs the gates. Then it replaces all media in `doc/assets/`, or none. It removes each GIF or PNG there that no tape lists.
6. It removes the temporary directory.

## The session

Each command of a tape runs in new user, mount, UTS and PID namespaces, as the mapped root.
The end of the session ends each process that it started, such as a language server.
VHS runs with a tmpfs over your home directory, so its browser writes no file there.
There, `/home` holds only the account `demo`, and the host name is `demo`.
The environment holds only `HOME`, `USER`, `LOGNAME`, `SHELL`, `PATH`, `TERM`, `COLORTERM`, `LANG` and the status file path.
`PATH` keeps your entries that resolve outside `/home`. The pinned tools must be among them, and Git comes from the host.

The session home holds these parts:

- `~/.config/nvim` is a clone of the recorded commit, so the repository `init.lua` enables Lazy and all modules.
- The plugins are at their `lazy-lock.json` commits. `:Lazy restore` installs them before the tapes run.
- The Blink matcher and the Mason registry are in place. Both download before the tapes run.
- The parsers of `:TSInstallAll` are in `~/.local/share/nvim/site`. nvim-treesitter builds them with `tree-sitter` and `gcc` before the tapes run.
- `~/orbit.nvim` is the project on camera. It is a new Git repository with one commit by `demo` of the tree of the recorded commit. It has no history, so no author address of the history can show.
- Two lines of `~/orbit.nvim/lua/orbit/modules/terminal/init.lua` have changes without a commit, so Git signs show.
- A Neovim without configuration opens five project files, one each second, before the tapes. The ShaDa file of that run is the history, so the dashboard lists five recent files and the project.

Before each tape, the recorder removes `~/.local/state/nvim`, the saved settings file and the Snacks picker history. Then it restores the history. So each tape starts with the same five recent files, no saved settings and no picker history.
The settings tape runs early, so the relative line numbers of each later tape show that the reset works.

The session has no Mason package. Hangar shows the Lua language server as running, because it comes from `PATH`.
Luacheck, the JSON language server and the Lua language server come from the pinned nixpkgs revision.
The JSON server reads `settings.schema.json`, so the settings tape shows the schema diagnostics.
`code.tape` and `git.tape` start Neovim in their hidden part. They wait until the Lua language server attached, then 15 s for its workspace load, about twice the load time on the recording host. Each GIF starts after that wait. `find.tape` opens a Lua file on camera, so it hides the same wait after the file opens.

## Gates

A gate that fails publishes nothing.

- **Tapes.** The first typed line of each tape is hidden and enters the session.
- **Beats.** Each `Wait+Screen` in a tape names text that only its beat shows. A beat that fails stops VHS.
- **Font.** `fc-match` resolves the regular, bold and italic font to the pinned package.
- **Tools.** In the session, each pinned tool comes from `/nix/store`. The recorder prints each path.
- **Plugins.** Each plugin checkout is at its locked commit.
- **Parsers.** A new Neovim process loads each registry parser and its highlight query from the session data. Each installed parser has its revision file and its queries.
- **Clean trees.** The configuration clone has no change before and after each tape.
- **Project.** Before and after each tape, the project holds exactly the two prepared changes.
- **History.** Orbit reads the five files of `HISTORY` as its recent files, newest first.
- **Statuses.** Each shell command of a tape ended with status 0.
- **Identifiers.** The transcript, without terminal controls, holds none of the patterns below.
- **Budgets.** Each file is 1280x720. Each GIF keeps the duration and byte budget of its `TAPES` entry. A still is at most 600 KB. All media together are at most 8 MB.

The identifier gate searches for these patterns, with your account and host name:

- `-dirty`
- `/home/<account>` and `C:\Users\<account>`
- `<account>@` and `@<hostname>`
- An email address other than `git@<host>`

A full-screen program moves the cursor between words, so the transcript can split a pattern.
The namespaces are the proof that no identifier is in the session. Inspect the frames too.
