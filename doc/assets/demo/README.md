# Record the demo

[record.lua](record.lua) records the README GIF and the three screenshots in a disposable session.
The session cannot read your Neovim configuration, your data or your home directory.

| Asset | Tape | Story |
| --- | --- | --- |
| `doc/assets/demo.gif` | [demo.tape](demo.tape) | The dashboard, the file picker, a file with Git signs, the key guide, the saved settings and a terminal split. |
| `doc/assets/dashboard.png`, `editing.png`, `hangar.png` | [screenshots.tape](screenshots.tape) | The dashboard, a file with Git signs and the Hangar tool view. |

## Record

The host needs Linux with user namespaces, Nix and Neovim 0.12 or newer.
It also needs Git, Bash, `script` and `unshare` from util-linux, and `fc-match` from fontconfig.
One nixpkgs revision pins [VHS](https://github.com/charmbracelet/vhs), ffmpeg, the font, Luacheck and the JSON language server.

1. Commit the recorder, the tapes and `project/`. Push the commit to `main`.
2. Run the recorder from the repository root:

   ```sh
   nix shell github:NixOS/nixpkgs/9166c1c574e359658c018c4a8a852ded7e553a18#{vhs,ffmpeg,luajitPackages.luacheck,vscode-langservers-extracted} -c nvim -l doc/assets/demo/record.lua
   ```

3. Inspect the screenshots, and the first, the middle and the last frame of the GIF.
4. Commit the media. Write `Recorded from commit <sha>.` in the commit body, with the commit that the recorder printed.

Never run the recorder automatically. A run needs the network: it clones the plugins.

| Option | Effect |
| --- | --- |
| `--out DIR` | Also copy the media, the tapes, the transcript and the status file to `DIR`. |
| `--rehearse` | Record a commit that is not on `origin/main` into `--out`. Publish nothing. |

## What a run does

1. It stops unless the worktree is clean and `HEAD` is an ancestor of `origin/main`.
2. It builds the pinned font and writes a fontconfig file that knows no other font.
3. It creates the session home in a new temporary directory.
4. It runs each tape in VHS. ffmpeg reduces the GIF to 15 frames each second and 128 colors.
5. It runs the gates. Then it replaces all four files in `doc/assets/`, or none.
6. It removes the temporary directory.

## The session

Each command of a tape runs in new user, mount and UTS namespaces, as the mapped root.
There, `/home` holds only the account `demo`, and the host name is `demo`.
The environment holds only `HOME`, `USER`, `LOGNAME`, `SHELL`, `PATH`, `TERM`, `COLORTERM`, `LANG` and the status file path.
`PATH` keeps your entries that resolve outside `/home`. Neovim, Git and the pinned tools must be among them.

The session home holds these parts:

- `~/.config/nvim` is a clone of the recorded commit, so the repository `init.lua` enables Lazy and all modules.
- The plugins are at their `lazy-lock.json` commits. `:Lazy restore` installs them before the tapes run.
- The Blink matcher is in place. Blink downloads it on its first load, before the tapes run.
- `~/project` is a new Git repository with one commit of [project/](project/README.md).
- Two lines of `~/project/lua/demo/greet.lua` have changes without a commit, so Git signs show.

The session has no Mason package. Luacheck and the JSON language server come from the pinned nixpkgs revision.
Without them, the Luacheck linter and the JSON server report a missing executable on camera.
The session has no Lua language server, so a Lua buffer shows the missing-executable warning for `lua_ls`.
The JSON server reads `settings.schema.json`, so the settings beat shows the schema diagnostics.

## Gates

A gate that fails publishes nothing.

- **Tapes.** The first typed line of each tape is hidden and enters the session.
- **Beats.** Each `Wait+Screen` in a tape names text that only its beat shows. A beat that fails stops VHS.
- **Font.** `fc-match` resolves the regular, bold and italic font to the pinned package.
- **Plugins.** Each plugin checkout is at its locked commit.
- **Clean trees.** The configuration clone has no change before and after each tape.
- **Statuses.** Each shell command of a tape ended with status 0.
- **Identifiers.** The transcript, without terminal controls, holds none of the patterns below.
- **Budgets.** Each file is 1280x720. The GIF is at most 45 s and 4 MB. A screenshot is at most 600 KB.

The identifier gate searches for these patterns, with your account and host name:

- `-dirty`
- `/home/<account>` and `C:\Users\<account>`
- `<account>@` and `@<hostname>`
- An email address other than `git@<host>`

A full-screen program moves the cursor between words, so the transcript can split a pattern.
The namespaces are the proof that no identifier is in the session. Inspect the frames too.
