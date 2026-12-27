# AGENTS Instructions

## Code

- Keep one public namespace under `orbit`.
- Write runtime code, tooling, generators and tests in Lua by default.
- Prefer Neovim built-in Lua APIs over Python packages or external runtime dependencies.
- Use another language only for a concrete limitation. Document the reason at its source.
- Keep JSON Schema and GitHub Actions YAML as declarative formats, not executable scripts.
- Give every module a `setup(opts)` entry point and matching `capture(opts)` / `restore(snapshot)` lifecycle hooks.
- Use explicit option types and validate settings before module activation.
- Annotate Lazy plugin spec lists with `LazySpec`, including every module's `spec()` return.
- Give snapshots, callback arguments and return values precise LuaDoc types; do not use generic `table` for known shapes.
- Prefer `vim.tbl_extend` for shallow overlays and `vim.tbl_deep_extend` for nested option maps.
- Preserve array replacement, explicit `false`, and lifecycle behavior when applying table merges.
- Keep declarations separate from runtime side effects.
- Keep cross-module dependencies explicit.
- Use hermetic Lua and local Git fixtures for Lazy startup tests. Do not download plugins during CI.
- Clone Lazy only when the configuration sets `bootstrap = true`, and only on first demand. Respect locked revisions and never replace existing checkouts.
- Treat activated plugin managers as restart-only; do not claim rollback of external plugin state.
- Native LSP must not duplicate Roslyn or TypeScript-tools registration.
- Keep specialist LSP diagnostics and solution selection independent of generic server registration.
- Make one owner responsible for each shared task.
- Collect Lazy specs from existing module entries. Do not maintain a second feature inventory.
- Use the Hangar registry in `orbit.modules.mason.registry` as the canonical inventory for managed tools and parsers.
- Let hangar.nvim gate tool activation. Consumers do not call Hangar or read its state files.
- Keep Python debug adapter paths platform-aware and delegate CoreCLR registration to its dotnet-cli owner.
- Keep each plugin spec independent of external plugin imports until Lazy activates that feature.
- Treat completion and snippet callback setup as restart-only; preserve SQL and JSX snippets without eager imports.
- Do not hardcode the total number of registered features in shared integration fixtures.
- Declare module types, defaults, bounds and descriptions only in the owning `init.lua` LuaDoc.
- Mark defaulted LuaDoc options as optional (`---@field name? type`); keep generated JSON property names unchanged.
- Generate `settings.schema.json` from LuaDoc annotations. Do not author module `schema.json` files.
- Use local LuaDoc classes for nested objects and typed arrays. Reject recursive class schemas.
- Preserve global, buffer-local and window-local option scope when options change owners.
- Preserve pre-existing Neovim filetype mappings when a feature disables or rolls back.
- Restore prior user key mappings when disabling or rolling back a mapping owner.
- Do not introduce global variables for internal state.
- Preserve commands, mappings and persistent data unless the approved plan changes them.
- Never overwrite a user-owned command. Create settings files only on explicit open.
- Own and reuse Neovim autocommand groups. Do not replay or duplicate event handlers on reload.
- Emit FilePost only once after a ready file; preserve existing observer execution counts.
- Keep Linux and Windows as equal targets for every feature.

## Git

- Write commits in [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) format.
- Start the type, the scope and the description in lowercase. Keep the case of code identifiers and proper nouns.
- For a non-trivial change, write a commit body that explains why.
- Mark a breaking change with `!` and a `BREAKING CHANGE:` footer.
- Author commits as the user alone. Add no agent trailers or links, such as `Co-Authored-By` or a session URL.
- Commit as the plan progresses.
- Before you push, squash related commits into one commit to keep the history clean.
- Keep each scoped change reviewable in its own commit.
- Push approved development work without requesting repeated user approval.
- Create a pull request only when the user explicitly requests one.
- Run the required Linux and Windows CI checks before merging each pull request.
- Use GitHub's `rebase` merge method when the reviewed change passes all required checks.
- Delete merged topic branches after verifying the target contains their changes.
- Report a blocked branch deletion; never report deletion without confirmation.
- Do not force-push or merge failed, incomplete, or unreviewed changes.
- Keep `.plans/`, logs, throwaway tests and personal settings outside tracked files.

## Releases

- Version releases with [Semantic Versioning 2.0.0](https://semver.org/).
- Name each release tag with the bare version, such as `1.2.3`. If the repo already uses a tag prefix, such as `v`, keep it.
- When you create a changelog, use [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) format. Keep the format of an existing changelog.
- Release in this order:
  1. Update the version files and the changelog in one commit, such as `chore(release): prepare 1.2.3`.
  2. Push the commit to the default branch.
  3. Wait until the branch pipeline of that commit passes. The tag pipeline checks the commit again and then publishes it.
  4. Tag that commit with an annotated tag: `git tag -a 1.2.3 -m "Release 1.2.3" <commit>`. The release workflow accepts no release candidate.
  5. Push the tag alone: `git push origin 1.2.3`. The tag pipeline creates the release and publishes any package.
- Push the commit and the tag in separate pushes. Do not use `git push --follow-tags`. One push starts two overlapping pipelines, and a single runner queues the tag pipeline.
- Push the tag only after the user approves it.

## Tests

- Add a test to the repo only when it guards behavior that no existing test covers.
- The test must fail when that behavior breaks. Weigh this before you add each test. A test that cannot fail hides the break that it claims to guard.
- Run throwaway tests freely to check your work.
- Keep throwaway tests out of the repo unless they meet the bar above.
- Test persisted settings, failure recovery and plugin boundaries through real entry points.
- Reject tests that only compare copied source text or duplicate configuration inventories.
- Validate saved settings before applying them. Preserve accepted settings when file reading or validation fails.
- On explicit reload, apply only changed option fields so unchanged buffer/window overrides survive.
- Observe only the configured settings path and replace the watcher on repeated setup.
- Run tests through `scripts/test.lua` so each suite gets private XDG directories.
- Run Neovim startup and behavior checks before claiming runtime compatibility.
- Fail required integration checks when dependencies are unavailable.
- Report missing prerequisites and tests that could not execute.

## Validation

- Load the `code-quality` skill before you change code.
- Run `just check` before you push a source change. It needs Nix, which pins the tools of `just check-files`.
- On Windows, run `just check-format`, `just schema` and `just test` instead.
- Run `just check-files` after you change only docs, workflows or configuration.
- Run `just schema` after you change settings or the schema.
- Run `just format` for Lua files and `just format-files` for the other files.
- When you add a file in a new language, add its formatter and its linter to `scripts/check-files.sh`.
- Keep the layout of `lua/orbit/modules/markdown/highlights.scm`. It is a changed copy of an upstream file, and a reformat hides our changes.

## CI

- Keep a CI check only when it catches a concrete failure that no existing check covers.
- Identify that failure before you add or keep the check.
- Apply the test rules to CI checks too.
- Run the repo's entry points against real inputs or isolated fixtures.
- Reject duplicate checks, source-text assertions, copied inventories and checks that only prove that a command or file exists. Such a check adds run time and catches no failure.
- Propagate command failures.
- Count a missing prerequisite or skipped required coverage as a failure. A skipped check otherwise reports success.
- After you change these rules, audit the repo against them.
- Validate changes locally. Then verify the required CI on the pushed commit. The CI environment differs from the local one.
- Set a time limit for each job, such as `timeout-minutes` or `timeout`. A hung job otherwise holds a runner until the host limit.
- Report each uncovered contract and each unavailable check.
- Name CI files in kebab-case by purpose, such as `deploy-production.yml`.
- Keep reserved host filenames, including `.gitlab-ci.yml`.
- Name workflows in Title Case, such as `Deploy Production`.
- Keep the repository name out of workflow names.
- Name the workflow that validates the whole repository by its action alone, such as `Validate`.
- Name job IDs in snake_case, such as `build_image`.
- Preserve proper nouns and code identifiers when applying case.
- Prefer a specific purpose, such as `deploy-production.yml`, over a vague name, such as `production.yml`.
- Omit redundant host or artifact words, as in `github-action-build.yml` and `build-workflow.yml`.
- Name each workflow, job and step by its target and action.
- Keep job display names unique within the repository. Required checks select a job by its name.
- Update dispatch references, dependencies, release gates, required check contexts and badges together when renaming CI artifacts.
- Let the release workflow call Validate on the tagged commit before it publishes.
- Start each release job with a check that the tagged commit is on the default branch. A tag can point at a commit that no branch pipeline checked.
- Match release jobs to the tag format of the version, such as `/^[0-9]+\.[0-9]+\.[0-9]+$/`.
- Protect the release tags. Only protected refs can read the release credentials.
- A tag pipeline uses the CI config of the tagged commit. Merge a CI change to the default branch before you tag.
- Run the checks in a workflow on `pull_request` and on `push` to branches.
- In a workflow with a `paths` filter, include each local action and each reusable workflow that the workflow uses. A change to one of them then starts the workflow.
- Start each GitHub step name with a verb, such as `Install Dependencies` or `Run Tests`.
- Run the release in a separate workflow on `push` of tags that match `[0-9]+.[0-9]+.[0-9]+`. GitHub tag filters are globs, such as `[0-9]+.[0-9]+.[0-9]+` and `[0-9]+.[0-9]+.[0-9]+-*`.
- Check out release jobs with `fetch-depth: 0`, so that the ancestry check sees the default branch.
- Keep release secrets in an environment that allows only the release tags. Protect the tags with a tag ruleset.
- Keep the Linux and Windows checks on pushes, pull requests, and a daily default-branch schedule.
- Require schema tests, generated-file checks and headless Neovim smoke tests.
- Call test suites in CI only through the `just` recipes.
- Run branch cleanup with a same-repository merged-PR guard and no untrusted code checkout.

## Docs

- Keep each doc concise and plain. Each sentence must carry information.
- Write only standing rules in `AGENTS.md`. A standing rule changes how an agent does later, unrelated tasks.
- Record a fact about one place or one failure at its source: a code comment, a test, a commit body, an ADR or an issue.
- Generate a reference for options, commands and an API from the code. Write Markdown by hand only for content that no declaration holds. A hand-copied table goes stale.
- Give the reason of a rule in the same list item, when an agent cannot derive it. The reason decides the cases that the rule does not name.
- Write English docs in US English, to the [ASD-STE100](https://www.asd-ste100.org/) writing rules:
  - Give one instruction in each sentence.
  - Write instructions in the imperative and in the active voice.
  - Use one word for one meaning, and one meaning for one word.
  - An instruction has 20 words or fewer. A description has 25 words or fewer.
- Review each sentence over these limits. Split it if it holds more than one instruction or fact.
- Use a numbered list for three or more instructions in a fixed order, also across sentences.
- Write a set of full-sentence items, or of more than five items, as a bullet list. Otherwise, the set can stay in one sentence, even when the sentence is over the limits.
- Write a non-English doc in two passes:
  1. Write an English draft to these rules.
  2. Translate the draft:
     1. Keep its sentence boundaries and one term for each concept.
     2. Keep commands, paths and code unchanged.
     3. Use the natural word order of the target language.
- Keep user installation and configuration instructions in `README.md`.
- Read [architecture](doc/architecture.md) before changing module boundaries.
- Read [settings](doc/settings.md) before changing saved settings or validation behavior.
- Keep commands and keys in [keys](doc/keys.md), and recipes and CI in [development](doc/development.md).
- Record the README media only with the [demo recorder](doc/assets/demo/README.md). Do not edit a recorded file.
