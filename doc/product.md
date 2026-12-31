# Product requirements

This document lists the behaviors that a complete orbit.nvim must have.
The README describes the behavior that exists now.

## Supported boundary

- Support Linux and Windows with Neovim 0.12 or newer.
- Configure public features under the `orbit` namespace.
- Keep native setup usable without plugin downloads.
- Activate optional plugins through explicit Lazy configuration.
- Preserve user commands, mappings, files, and accepted settings during failures.
- Keep the tool state in Hangar. Its registry is the only list of tools.

## Functional contract

Each gate is a group of behaviors that must hold on Linux and Windows.
Each gate needs a module that owns it and a test result from both platforms.
The module manifest is the list of modules.

| Gate | Area | Required behavior |
| --- | --- | --- |
| G01 | Configuration | Validate LuaDoc-derived settings before activation. Support a setup that applies all or nothing, saved settings, reload, watch, and a settings command that replaces no user command. |
| G02 | Editor | Preserve global, buffer, and window option scopes. Detect Compose and JSX files. Restore prior filetype rules when disabled. |
| G03 | Startup | Handle empty, file, and directory arguments. Preserve backing buffers, one-shot FilePost, EditorConfig application, and observer counts. |
| G04 | Editing | Provide save, copy, comments, conversions, project roots, buffer cycling, and safe buffer cleanup. Use one explicit buffer-order owner. |
| G05 | Terminals | Provide split and floating sessions. Preserve live jobs while hidden. Replace exited sessions. Restore windows and honor platform shell arguments. |
| G06 | Plugin loading | Bootstrap only with explicit opt-in. Respect locked revisions. Collect specs from module entries. Use `orbit.plugins` as the bundled import. |
| G07 | Theme and UI | Provide theme selection, reload, explicit persistence, diagnostic/plugin highlights, statusline, tabline, and color preview through independently configurable owners. |
| G08 | Dashboard and pickers | Render configured dashboard sections and picker layouts. Preserve picker navigation, notifications, statuscolumn, and auxiliary Snacks behavior. |
| G09 | File navigation | Provide Oil, nvim-tree, and Harpoon entry points. Preserve chosen files, project roots, and saved Harpoon lists across restarts. |
| G10 | Menu and discoverability | Provide file/tree context menus and keyguide groups. Preserve native selection, captured actions, temporary mappings, and complete disposal. |
| G11 | Side layouts | Provide layout toggling and window selection. Position Trouble views by their requested side without capturing unrelated windows. |
| G12 | Generic LSP | Register configured servers once. Preserve capabilities, diagnostics, keymaps, language defaults, failure isolation, and managed-tool enablement. |
| G13 | C# provider | Run Roslyn through its owner. Honor solution selection and enablement. Publish real diagnostics from a temporary C# project. |
| G14 | TypeScript server | Run the real TypeScript 7 language server from the project or from `PATH`. Preserve diagnostics and inlays. Serve a TypeScript 5 project with its own version. |
| G15 | Python debugging | Launch and attach through debugpy. Reach a breakpoint, continue, disconnect, and clean UI listeners without duplicate sessions. |
| G16 | .NET tools | Provide manager, build, publish, global.json, debug, and attach commands. Delegate CoreCLR registration to the dotnet-cli owner. |
| G17 | Formatting and linting | Preserve per-buffer ownership, debounce, cancellation, and managed-tool filtering. Use real SQLFluff project configuration and stdin arguments. |
| G18 | Parsing | Provide configured parser installation, context, autotag, C#/SQL injections, and T-SQL syntax/fences. Take the parsers of `:TSInstallAll` from the registry. |
| G19 | Markdown preview | Build, start, update, toggle, and stop preview. Observe the resulting document through a real browser connection. |
| G20 | Notes | Attach an explicit Obsidian vault. Preserve frontmatter and agent-note exclusions. Own Markdown conceal and highlight changes; they apply at vault activation and are restart-only. |
| G21 | Completion and snippets | Provide Insert and commandline completion, acceptance, search controls, snippet navigation/cleanup, T-SQL assets, JSX extensions, and supported native build paths. |
| G22 | Editor integrations | Provide icons, Git signs, diagnostics/TODO, matchup, and indentation through their real plugin entry points and highlight owners. |
| G23 | Managed tools | Use the Hangar registry for tools and parsers. Preserve state, UI ownership, selections, install operations, and activation filtering. |
| G24 | Recovery | Remove stale ShaDa temporary files on Windows. Regenerate a Pyright stub, and restore the old one after a failure. Preserve persistent files and failed-operation backups. |
| G25 | Product readiness | Verify standalone installation, combined plugin activation, current documentation, a startup time inside the limits of its test, required CI, and release readiness. |

## Verification rules

1. Test each behavior through the public entry point or real user input.
2. Record the exact revision, platform, prerequisite versions, command, and result.
3. Reuse an earlier result when it covers the same behavior.
4. Add a test to the repository only for a behavior that no other test covers.
5. Prove that a new regression test fails on the fault that it guards.
6. Fail required integrations when prerequisites are unavailable.
7. Before a merge, get an independent review without open findings and passing checks on both platforms.

Offline suites use local fixtures and do not download plugins.
A separate workflow downloads the pinned plugins and installs the tools that the live suites need.
Fixtures isolate configuration, caches, state, projects, vaults, and processes.

The external session targets are Roslyn, TypeScript 7, debugpy, CoreCLR, SQLFluff, and Markdown preview.
For the other registry entries, the tests cover configuration, arguments, registration and enablement.
Other versions of these tools are not in the test matrix.

The terminal tests cover Neovim input, Linux `sh`, and Windows `pwsh`.
Another user interface needs its own test.
The tests of the native completion parts include the Blink matcher and the LuaSnip regex build.

## Interface and data ownership

- Keep `setup`, `capture`, and `restore` in each module.
- Declare module options only in each owning `init.lua` LuaDoc.
- Generate the bundled settings schema from those declarations.
- Keep explicit `false`, array replacement, and restart-only behavior.
- Never replace a user command. Restore each user mapping that Orbit replaced.
- Keep plugin-manager and callback activation restart-only where rollback cannot restore external state.
- Preserve existing Orbit settings and plugin-owned persisted data.
- Create settings files only through explicit settings open.
- Persist theme selection through an explicit settings action.
- Preserve accepted settings and disk contents when a save fails.
- Keep explicit custom Lazy imports supported.
- Keep current upstream provider APIs and behavior guards where integrations require them.

## Completion gates

1. Fix the text of G01-G25 and the result that proves each gate.
2. Complete the behaviors that stay, with a result from both platforms.
3. Remove the parts that served only the move from the old configuration, after the last source audit.
4. Pass the verification of a standalone installation and close the completion issue.

The final package uses current Orbit interfaces and paths.
It does not require another configuration checkout, framework cache, or source comparison during normal development.
Functional regression tests, schema checks, and platform integration remain product requirements.
Release publication follows the repository's versioning and approval rules.

## Release validation

Release acceptance requires passing Linux and Windows quality checks.
Live suites run on lock or live test changes and on manual demand. They do not block a release.
The recorded results of the integration and the standalone installation stay valid for 1.0.0.
The last validation of a release does not repeat those live sessions.
