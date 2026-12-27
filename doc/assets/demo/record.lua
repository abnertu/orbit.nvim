-- Record the README GIFs and stills from a pushed commit, in a disposable session.
-- Usage: nvim -l doc/assets/demo/record.lua [--out DIR] [--rehearse]
-- See README.md in this directory.
local uv = vim.uv
local MEDIA = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h")
local ASSETS = vim.fs.dirname(MEDIA)
local REPO = vim.fs.dirname(vim.fs.dirname(ASSETS))

-- The font comes from this nixpkgs revision. README.md takes the tools from it too.
local NIXPKGS = "github:NixOS/nixpkgs/9166c1c574e359658c018c4a8a852ded7e553a18"
local FONT = { family = "FiraCode Nerd Font", package = "nerd-fonts.fira-code" }
local ACCOUNT = "demo"
local HOME = "/home/" .. ACCOUNT
local HOST = "demo"
local WIDTH, HEIGHT = 1280, 720
local ENTER = [[Type 'source "$ORBIT_DEMO_ENTER"']]
local GIF_FILTER = "fps=15,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];"
  .. "[b][p]paletteuse=dither=none:diff_mode=rectangle"

---@class Orbit.DemoTape
---@field name string Tape file name without its extension.
---@field commands string[] Shell commands that the tape runs, in the order in which they end.
---@field gif? {seconds: number, bytes: integer} Budget of the published GIF.
---@field screenshots string[] Published screenshots.

-- Each tape starts from the same state, so the order only matters as evidence:
-- the settings tape runs early, and the later tapes show that its file is gone.
---@type Orbit.DemoTape[]
local TAPES = {
  {
    name = "screenshots",
    commands = { "nvim" },
    screenshots = { "dashboard.png", "keys.png", "hangar.png" },
  },
  {
    name = "settings",
    commands = { "nvim" },
    gif = { seconds = 22, bytes = 1200000 },
    screenshots = {},
  },
  {
    name = "demo",
    commands = { "git status --short", "nvim" },
    gif = { seconds = 30, bytes = 2500000 },
    screenshots = {},
  },
  {
    name = "find",
    commands = { "nvim" },
    gif = { seconds = 15, bytes = 1500000 },
    screenshots = {},
  },
  {
    name = "code",
    commands = { "nvim lua/orbit/modules/terminal/init.lua" },
    gif = { seconds = 18, bytes = 1500000 },
    screenshots = {},
  },
  {
    name = "git",
    commands = { "nvim lua/orbit/modules/terminal/init.lua" },
    gif = { seconds = 15, bytes = 1200000 },
    screenshots = {},
  },
}
local SCREENSHOT_BYTES = 600000
local TOTAL_BYTES = 8000000
-- The session takes these tools from the pinned nixpkgs revision. The pickers search
-- with rg and fd. nvim-treesitter builds the parsers with tree-sitter and cc, and
-- fetches them with curl and tar.
local PINNED_TOOLS = {
  "nvim",
  "rg",
  "fd",
  "luacheck",
  "vscode-json-language-server",
  "lua-language-server",
  "tree-sitter",
  "cc",
  "curl",
  "tar",
}

-- The project on camera: the tree of the recorded commit, as a new repository.
local PROJECT = HOME .. "/orbit.nvim"
-- After the first commit of the project, each edit replaces one line, so Git signs show.
---@type {file: string, from: string, to: string}[]
local EDITS = {
  {
    file = "lua/orbit/modules/terminal/init.lua",
    from = "if accepted and accepted.enabled then",
    to = "if accepted ~= nil and accepted.enabled then",
  },
  {
    file = "lua/orbit/modules/terminal/init.lua",
    from = "if not accepted or not accepted.enabled then",
    to = "if accepted == nil or not accepted.enabled then",
  },
}
-- Session state that a tape can leave behind. The recorder removes it before each tape,
-- and then restores the seeded history.
local RESET = { ".local/state/nvim", ".local/share/nvim/settings.json", ".local/share/nvim/snacks" }
-- The files that a session Neovim opens before the tapes, oldest first. The dashboard
-- lists them newest first, with their project below. Keep each name out of the
-- Wait+Screen texts of the tapes. Keep each file that a tape opens out of the list.
local HISTORY = {
  "README.md",
  "settings.schema.json",
  "doc/keys.md",
  "lua/orbit/modules/theme/palette.lua",
  "lua/orbit/modules/editor/init.lua",
}
-- ShaDa stores whole seconds, and the dashboard orders files of one second at random.
local SEED_PAUSE = "1100m"

-- Each session shell has this prompt and writes one status line for each command.
-- Without HISTFILE unset, the first prompt repeats a command of an earlier shell.
local BASHRC = [[
PS1='$ '
unset HISTFILE
PROMPT_COMMAND='s=$?; printf "%s\t%s\n" "$s" "$(HISTTIMEFORMAT= history 1 | sed "s/^ *[0-9]* *//")" >>"$ORBIT_DEMO_STATUS"'
]]
local GITCONFIG =
  "[user]\n\tname = demo\n\temail = demo@demo.invalid\n[init]\n\tdefaultBranch = main\n"

-- Leave the warm-up with an error unless the Blink matcher arrives. Blink writes
-- the version `v0.0.0` before the download, and the release tag after it.
local WARM = "+lua local dir = vim.fn.stdpath('data') .. '/lazy/blink.cmp/target/release/'"
  .. " if not vim.wait(120000, function()"
  .. " local ok, version = pcall(vim.fn.readfile, dir .. 'version')"
  .. " return ok and version[1] ~= 'v0.0.0'"
  .. " and vim.uv.fs_stat(dir .. 'libblink_cmp_fuzzy.so') ~= nil"
  .. " end, 200) then vim.cmd.cquit() end"

-- Leave with an error unless the Mason registry knows the packages.
-- A Lua error in a +lua argument does not change the exit status, so pcall catches it.
local REGISTRY = "+lua local ok = pcall(function() local registry = require('mason-registry')"
  .. " registry.refresh() assert(registry.get_package('lua-language-server')) end)"
  .. " if not ok then vim.cmd.cquit() end"

-- Install the parsers of :TSInstallAll. The task ends only after each parser, its
-- revision file and its query link are in place. A poll of the installed parsers
-- can end earlier, because nvim-treesitter writes the parser file first.
local PARSERS = "+lua local ok, done = pcall(function()"
  .. " local parsers = require('orbit.modules.treesitter_plugins.commands').parsers()"
  .. " return require('nvim-treesitter').install(parsers):wait(300000) end)"
  .. " if not (ok and done == true) then vim.cmd.cquit() end"

-- Leave with an error unless each registry parser loads from the session data with
-- its revision file and its highlight query, and each installed parser has its
-- revision file and its query directory. A new process sees the installed files.
local PARSER_GATE = "+lua local ok = pcall(function()"
  .. " local data = vim.fs.normalize(vim.fn.stdpath('data'))"
  .. " local site = data .. '/site/'"
  .. " local function below(path) return path ~= nil"
  .. " and vim.startswith(vim.fs.normalize(path), data) end"
  .. " for _, name in ipairs(require('orbit.modules.treesitter_plugins.commands').parsers()) do"
  .. " assert(below(vim.api.nvim_get_runtime_file('parser/' .. name .. '.so', false)[1]))"
  .. " assert(vim.treesitter.language.add(name))"
  .. " local query = 'queries/' .. name .. '/highlights.scm'"
  .. " assert(below(vim.api.nvim_get_runtime_file(query, false)[1]))"
  .. " assert(vim.treesitter.query.get(name, 'highlights'))"
  .. " end"
  .. " for _, name in ipairs(require('nvim-treesitter').get_installed('parsers')) do"
  .. " assert(vim.uv.fs_stat(site .. 'parser-info/' .. name .. '.revision'))"
  .. " assert(vim.uv.fs_stat(site .. 'queries/' .. name))"
  .. " end end)"
  .. " if not ok then vim.cmd.cquit() end"

---Stop the run. The caller removes the work directory and publishes nothing.
---@param message string
local function reject(message)
  error({ rejected = message }, 0)
end

---@param path string
---@return string
local function read(path)
  local file = assert(io.open(path, "rb"))
  local text = file:read("*a")
  file:close()
  return text
end

---@param path string
---@param text string
local function write(path, text)
  local file = assert(io.open(path, "wb"))
  file:write(text)
  file:close()
end

---Run one command and return its trimmed output.
---@param argv string[]
---@param opts? {cwd?: string, env?: table<string, string>, check?: boolean}
---@return string output
---@return integer code
local function run(argv, opts)
  opts = opts or {}
  local result = vim.system(argv, { cwd = opts.cwd, env = opts.env, text = true }):wait()
  if result.code ~= 0 and opts.check ~= false then
    io.stderr:write(result.stdout or "", result.stderr or "")
    reject(table.concat(argv, " ") .. " failed")
  end

  return vim.trim(result.stdout or ""), result.code
end

---The argv that runs a command inside the session of a work directory.
---@param root string
---@param argv string[]
---@return string[]
local function session_argv(root, argv)
  -- The PID namespace ends each language server with the session.
  local enter = {
    "unshare",
    "--map-root-user",
    "--mount",
    "--uts",
    "--pid",
    "--fork",
    "--kill-child",
    "--mount-proc",
    "--",
  }
  -- A copy in the work directory: the transcript then names no path of the maintainer.
  local script = vim.fs.joinpath(root, "record.lua")
  vim.list_extend(enter, { uv.fs_realpath(vim.v.progpath), "-l", script, "--enter", root, "--" })
  return vim.list_extend(enter, argv)
end

---The argv that runs VHS with an empty home directory. Its browser finds the home
---through the account database, not HOME, and writes a certificate store there.
---A tmpfs hides the home, and an inner user namespace maps back the caller's IDs.
---@param tape string
---@return string[]
local function vhs_argv(tape)
  local home = assert(uv.os_get_passwd()).homedir
  local ids = ("--map-user=%d --map-group=%d"):format(uv.getuid(), uv.getgid())
  return {
    "unshare",
    "--map-root-user",
    "--mount",
    "--",
    "sh",
    "-c",
    'mount -t tmpfs tmpfs "$1" && shift && exec unshare --user ' .. ids .. ' -- "$@"',
    "sh",
    home,
    "vhs",
    "--quiet",
    tape,
  }
end

---Run one command inside the session.
---@param root string
---@param argv string[]
---@param check? boolean
---@return string output
---@return integer code
local function session(root, argv, check)
  return run(session_argv(root, argv), { check = check })
end

---The caller's PATH as the session sees it: resolved, and without the hidden home.
---@return string
local function session_path()
  local entries = {}
  for _, entry in ipairs(vim.split(vim.env.PATH or "", ":", { plain = true })) do
    local real = uv.fs_realpath(entry)
    if real and not vim.startswith(real, "/home/") and not vim.list_contains(entries, real) then
      entries[#entries + 1] = real
    end
  end

  return table.concat(entries, ":")
end

---Become the session, then run a command in it. This runs in new user, mount and
---UTS namespaces: an empty /home that holds only the account `demo`, and the host
---name `demo`. So no command of the session can read or show the maintainer's
---home, account or host name. Lua has no API for these calls; LuaJIT FFI has.
---@param root string
---@param argv string[]
local function enter(root, argv)
  local ffi = require("ffi")
  ffi.cdef([[
    int mount(const char *source, const char *target, const char *type,
              unsigned long flags, const void *data);
    int sethostname(const char *name, size_t length);
    int clearenv(void);
    int setenv(const char *name, const char *value, int overwrite);
    int chdir(const char *path);
    int execvp(const char *file, const char *const argv[]);
  ]])
  local bind = 4096 -- MS_BIND
  local environment = {
    HOME = HOME,
    USER = ACCOUNT,
    LOGNAME = ACCOUNT,
    SHELL = assert(uv.fs_realpath(vim.fn.exepath("bash")), "bash is not on PATH"),
    PATH = session_path(),
    TERM = vim.env.TERM or "xterm-256color",
    COLORTERM = "truecolor",
    LANG = "C.UTF-8",
    ORBIT_DEMO_STATUS = vim.fs.joinpath(root, "status"),
  }
  assert(ffi.C.mount("tmpfs", "/home", "tmpfs", 0, nil) == 0, "cannot hide /home")
  assert(uv.fs_mkdir(HOME, 493))
  assert(ffi.C.mount(vim.fs.joinpath(root, "home"), HOME, nil, bind, nil) == 0, "cannot bind")
  assert(ffi.C.sethostname(HOST, #HOST) == 0, "cannot set the host name")
  assert(ffi.C.clearenv() == 0)
  for name, value in pairs(environment) do
    assert(ffi.C.setenv(name, value, 1) == 0)
  end

  assert(ffi.C.chdir(HOME) == 0)
  local list = ffi.new("const char *[?]", #argv + 1)
  for index, value in ipairs(argv) do
    list[index - 1] = value
  end

  ffi.C.execvp(argv[1], list)
  error("cannot run " .. argv[1])
end

---Reject a tape that types anything before its hidden line enters the session.
---@param tape Orbit.DemoTape
local function check_tape(tape)
  local hidden = false
  for line in vim.gsplit(read(vim.fs.joinpath(MEDIA, tape.name .. ".tape")), "\n") do
    if line == "Hide" or line == "Show" then
      hidden = line == "Hide"
    elseif vim.startswith(line, "Type") then
      if line ~= ENTER or not hidden then
        reject(tape.name .. ".tape must enter the session first, hidden")
      end

      return
    end
  end

  reject(tape.name .. ".tape never enters the session")
end

---The commit to record: a clean worktree whose HEAD is on origin/main.
---@param rehearse boolean
---@return string sha
local function source_commit(rehearse)
  if run({ "git", "-C", REPO, "status", "--porcelain" }) ~= "" then
    reject("The worktree is dirty; commit first")
  end

  local _, code = run(
    { "git", "-C", REPO, "merge-base", "--is-ancestor", "HEAD", "origin/main" },
    { check = false }
  )
  if code ~= 0 and not rehearse then
    reject("HEAD is not on origin/main; push the recorder first")
  end

  return (run({ "git", "-C", REPO, "rev-parse", "HEAD" }))
end

---Write a fontconfig file that knows only the pinned font. Return its path.
---@param root string
---@return string
local function pin_font(root)
  local store =
    run({ "nix", "build", "--no-link", "--print-out-paths", NIXPKGS .. "#" .. FONT.package })
  local config = vim.fs.joinpath(root, "fonts.conf")
  write(
    config,
    table.concat({
      '<?xml version="1.0"?>',
      '<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">',
      "<fontconfig>",
      "  <dir>" .. store .. "/share/fonts</dir>",
      "  <cachedir>" .. vim.fs.joinpath(root, "fontcache") .. "</cachedir>",
      "</fontconfig>",
      "",
    }, "\n")
  )
  for _, style in ipairs({ "Regular", "Bold", "Italic" }) do
    local file = run(
      { "fc-match", "--format", "%{file}", FONT.family .. ":style=" .. style },
      { env = { FONTCONFIG_FILE = config } }
    )
    if not vim.startswith(file, store .. "/") then
      reject(("%s %s resolves to %s, outside the pinned font"):format(FONT.family, style, file))
    end

    print(("fc-match %s:style=%s -> %s"):format(FONT.family, style, file))
  end

  return config
end

---Reject a configuration checkout that the session changed.
---@param root string
---@param moment string
local function require_clean_clone(root, moment)
  local clone = HOME .. "/.config/nvim"
  local status = session(root, { "git", "-C", clone, "status", "--porcelain" })
  if status ~= "" then
    local diff = session(root, { "git", "-C", clone, "diff" })
    reject(("The configuration checkout is dirty %s:\n%s\n%s"):format(moment, status, diff))
  end
end

---The state of the project: its changed files and its diff.
---@param root string
---@return string
local function project_state(root)
  local git = { "git", "-C", PROJECT }
  local status = session(root, vim.list_extend(vim.deepcopy(git), { "status", "--porcelain" }))
  return status .. "\n" .. session(root, vim.list_extend(vim.deepcopy(git), { "diff" }))
end

---The seeded history file, outside the session home.
---@param root string
---@return string
local function seed_path(root)
  return vim.fs.joinpath(root, "seed", "main.shada")
end

---Remove the state that a tape can leave behind, then restore the seeded history.
---So each tape starts with the same recent files.
---@param root string
local function reset_state(root)
  for _, name in ipairs(RESET) do
    local stale = vim.fs.joinpath(root, "home", name)
    assert(not uv.fs_lstat(stale) or vim.fn.delete(stale, "rf") == 0, "cannot remove " .. stale)
  end
  local shada = vim.fs.joinpath(root, "home", ".local/state/nvim/shada")
  assert(vim.fn.mkdir(shada, "p") == 1)
  assert(uv.fs_copyfile(seed_path(root), vim.fs.joinpath(shada, "main.shada")))
end

---Open the files of HISTORY in a Neovim without configuration, one each second, and
---keep its ShaDa file as the seed. Check that Orbit reads the same history.
---@param root string
local function seed_history(root)
  local paths = {}
  for _, file in ipairs(HISTORY) do
    if not uv.fs_stat(vim.fs.joinpath(root, "home", vim.fs.basename(PROJECT), file)) then
      reject(file .. " is not in the project")
    end
    paths[#paths + 1] = PROJECT .. "/" .. file
  end
  local list = vim.inspect(paths, { newline = " ", indent = "" })
  session(root, {
    "nvim",
    "--headless",
    "-u",
    "NONE",
    "-i",
    seed_path(root),
    ("+lua for _, path in ipairs(%s) do vim.cmd.edit(path) vim.cmd.sleep(%q) end"):format(
      list,
      SEED_PAUSE
    ),
    "+qa",
  })

  reset_state(root)
  local newest = vim.inspect(vim.fn.reverse(paths), { newline = " ", indent = "" })
  local check = ("+lua if not vim.deep_equal(vim.v.oldfiles, %s) then vim.cmd.cquit() end"):format(
    newest
  )
  local _, code = session(root, { "nvim", "--headless", check, "+qa" }, false)
  if code ~= 0 then
    reject("The session history differs from HISTORY")
  end
end

---Reject a session that finds a pinned tool outside the Nix store, such as a tool of
---the host that a missing package uncovers.
---@param root string
local function check_tools(root)
  for _, tool in ipairs(PINNED_TOOLS) do
    local path = session(root, { "bash", "-c", 'command -v "$1"', "bash", tool }, false)
    if not vim.startswith(path, "/nix/store/") then
      reject(
        ("%s must come from /nix/store; the session finds %s"):format(
          tool,
          path ~= "" and path or "none"
        )
      )
    end

    print(("tool %s -> %s"):format(tool, path))
  end
end

---Create the session home: the configuration of the recorded commit, its locked
---plugins and the project with two uncommitted edits. Return the project state.
---@param root string
---@param sha string
---@return string
local function prepare(root, sha)
  local home = vim.fs.joinpath(root, "home")
  local clone = vim.fs.joinpath(home, ".config", "nvim")
  assert(vim.fn.mkdir(vim.fs.joinpath(home, ".config"), "p") == 1)
  write(vim.fs.joinpath(home, ".bashrc"), BASHRC)
  write(vim.fs.joinpath(home, ".gitconfig"), GITCONFIG)
  -- A local clone hard-links objects, which fails across file systems.
  run({ "git", "clone", "--quiet", "--no-hardlinks", REPO, clone })
  -- The remote holds a path of the maintainer.
  run({ "git", "-C", clone, "remote", "remove", "origin" })
  if run({ "git", "-C", clone, "rev-parse", "HEAD" }) ~= sha then
    reject("The configuration checkout is not at " .. sha)
  end

  check_tools(root)

  -- The undefined :Lazy command is a demand event: Orbit clones Lazy at its locked
  -- commit, Lazy installs the plugins, and restore checks out each locked commit.
  -- Blink downloads its matcher on its first load, so that happens here too.
  -- Hangar reads the state of each tool from the Mason registry, so the registry
  -- comes here too. Without it, each tool shows the status Unknown.
  session(root, {
    "nvim",
    "--headless",
    "+Lazy! restore",
    "+Lazy! load blink.cmp mason.nvim",
    WARM,
    REGISTRY,
    "+qa",
  })
  local plugins = HOME .. "/.local/share/nvim/lazy/"
  for name, lock in pairs(vim.json.decode(read(vim.fs.joinpath(clone, "lazy-lock.json")))) do
    local head = session(root, { "git", "-C", plugins .. name, "rev-parse", "HEAD" }, false)
    if head ~= lock.commit then
      reject(name .. " is not at its locked commit")
    end
  end

  -- The parsers that :TSInstallAll installs, so the media show the highlights that a
  -- user gets. A new process checks them.
  session(root, { "nvim", "--headless", "+Lazy! load nvim-treesitter", PARSERS, "+qa" })
  local _, gate = session(
    root,
    { "nvim", "--headless", "+Lazy! load nvim-treesitter", PARSER_GATE, "+qa" },
    false
  )
  if gate ~= 0 then
    reject("A registry parser is missing from the session")
  end

  require_clean_clone(root, "after the plugin and parser installation")

  -- The project holds the tree of the recorded commit without its history, so no
  -- author address of the history can show.
  local project = vim.fs.joinpath(home, vim.fs.basename(PROJECT))
  local archive = vim.fs.joinpath(root, "project.tar")
  assert(vim.fn.mkdir(project, "p") == 1)
  run({ "git", "-C", clone, "archive", "--format=tar", "-o", archive, "HEAD" })
  run({ "tar", "-xf", archive, "-C", project })
  assert(os.remove(archive))
  local git = { "git", "-C", PROJECT }
  session(root, vim.list_extend(vim.deepcopy(git), { "init", "--quiet" }))
  session(root, vim.list_extend(vim.deepcopy(git), { "add", "--all" }))
  session(root, vim.list_extend(vim.deepcopy(git), { "commit", "--quiet", "-m", "orbit.nvim" }))
  for _, edit in ipairs(EDITS) do
    local path = vim.fs.joinpath(project, edit.file)
    local text, count = read(path):gsub(vim.pesc(edit.from), (edit.to:gsub("%%", "%%%%")))
    if count ~= 1 then
      reject(edit.file .. " does not hold `" .. edit.from .. "` once")
    end

    write(path, text)
  end

  seed_history(root)
  return project_state(root)
end

---Run one tape in VHS. Return its GIF, reduced to its published form.
---@param root string
---@param tape Orbit.DemoTape
---@param fontconfig string
---@param project string The project state that each tape must keep.
---@return string gif
local function render(root, tape, fontconfig, project)
  local frames = vim.fs.joinpath(root, tape.name .. ".vhs.gif")
  local gif = vim.fs.joinpath(root, tape.name .. ".gif")
  local path = vim.fs.joinpath(root, tape.name .. ".tape")
  write(
    path,
    ('Output "%s"\n%s'):format(frames, read(vim.fs.joinpath(MEDIA, tape.name .. ".tape")))
  )
  local command = table.concat(
    vim.tbl_map(
      vim.fn.shellescape,
      session_argv(root, { "bash", "-c", "cd " .. PROJECT .. " && exec bash" })
    ),
    " "
  )
  local transcript = vim.fs.joinpath(root, "transcript")
  local script = "script --quiet --flush --append --command %s %s\n"
  write(
    vim.fs.joinpath(root, "enter.sh"),
    script:format(vim.fn.shellescape(command), vim.fn.shellescape(transcript))
  )
  local environment = {
    FONTCONFIG_FILE = fontconfig,
    ORBIT_DEMO_ENTER = vim.fs.joinpath(root, "enter.sh"),
  }
  reset_state(root)

  require_clean_clone(root, "before " .. tape.name .. ".tape")
  if project_state(root) ~= project then
    reject("The project gate rejects the state before " .. tape.name .. ".tape")
  end

  -- Screenshot paths in a tape are relative to the work directory.
  run(vhs_argv(path), { cwd = root, env = environment })
  require_clean_clone(root, "after " .. tape.name .. ".tape")
  if project_state(root) ~= project then
    reject("The project gate rejects " .. tape.name .. ".tape: it changed " .. PROJECT)
  end
  if tape.gif then
    run({ "ffmpeg", "-v", "error", "-y", "-i", frames, "-filter_complex", GIF_FILTER, gif })
  end

  return gif
end

---A transcript as text, without terminal controls.
---@param raw string
---@return string
local function clean(raw)
  raw = raw:gsub("\27%][^\7\27]*\7", ""):gsub("\27%][^\7\27]*\27\\", "")
  raw = raw:gsub("\27%[[0-?]*[ -/]*[@-~]", "")
  return (raw:gsub("\27[()][0-9A-Za-z]", ""):gsub("\27[=>78]", ""):gsub("%z", ""))
end

---Each maintainer identifier that a cleaned transcript holds.
---@param text string
---@param account string
---@param hostname string
---@return string[]
local function identifiers(text, account, hostname)
  local found = {}
  local lower = text:lower()
  local fixed = {
    "-dirty",
    "/home/" .. account,
    "c:\\users\\" .. account,
    account .. "@",
    "@" .. hostname,
  }
  for _, needle in ipairs(fixed) do
    if lower:find(needle:lower(), 1, true) then
      found[#found + 1] = needle
    end
  end

  for address in text:gmatch("[%w.+-]+@[%w-]+%.[%w.-]*%a%a") do
    if not vim.startswith(address, "git@") then
      found[#found + 1] = address
    end
  end

  return found
end

---Accept only the expected commands, each with status 0.
---@param status string
local function check_statuses(status)
  local expected = {}
  for _, tape in ipairs(TAPES) do
    vim.list_extend(expected, tape.commands)
  end

  local ran = {}
  for line in vim.gsplit(status, "\n", { trimempty = true }) do
    local code, command = line:match("^(%d+)\t(.*)$")
    -- The first prompt of a shell writes a line without a command.
    if command ~= "" and command ~= "clear" then
      if code ~= "0" then
        reject(("`%s` ended with status %s"):format(command, code))
      end

      ran[#ran + 1] = command
    end
  end

  if not vim.deep_equal(ran, expected) then
    reject("The recorded commands differ from the tapes: " .. table.concat(ran, "; "))
  end
end

---Reject an image outside its size or byte budget. Return its summary.
---@param path string
---@param budget {seconds?: number, bytes: integer}
---@return string
local function check_budget(path, budget)
  local entries = "stream=width,height:format=duration,size"
  local probe = run({ "ffprobe", "-v", "error", "-show_entries", entries, "-of", "json", path })
  local data = vim.json.decode(probe)
  local width, height = data.streams[1].width, data.streams[1].height
  local bytes = assert(uv.fs_stat(path)).size
  local seconds = budget.seconds and tonumber(data.format.duration) or 0
  local summary = ("%s: %dx%d, %d bytes"):format(vim.fs.basename(path), width, height, bytes)
  if budget.seconds then
    summary = ("%s, %.1f s"):format(summary, seconds)
  end

  if width ~= WIDTH or height ~= HEIGHT then
    reject(("%s; expected %dx%d"):format(summary, WIDTH, HEIGHT))
  end

  if bytes > budget.bytes or seconds > (budget.seconds or 0) then
    reject(summary .. "; over its budget")
  end

  return summary
end

---Record every tape and run the gates. Return the files to publish.
---@param root string
---@param sha string
---@return string[]
local function record(root, sha)
  local fontconfig = pin_font(root)
  local project = prepare(root, sha)
  local media = {}
  for _, tape in ipairs(TAPES) do
    local gif = render(root, tape, fontconfig, project)
    if tape.gif then
      print(check_budget(gif, tape.gif))
      media[#media + 1] = gif
    end

    for _, name in ipairs(tape.screenshots) do
      local path = vim.fs.joinpath(root, name)
      if not uv.fs_stat(path) then
        reject(tape.name .. ".tape did not write " .. name)
      end

      print(check_budget(path, { bytes = SCREENSHOT_BYTES }))
      media[#media + 1] = path
    end
  end

  local total = 0
  for _, path in ipairs(media) do
    total = total + assert(uv.fs_stat(path)).size
  end

  if total > TOTAL_BYTES then
    reject(("The media hold %d bytes, over the total budget of %d"):format(total, TOTAL_BYTES))
  end

  print(("total: %d bytes"):format(total))
  check_statuses(read(vim.fs.joinpath(root, "status")))
  local found = identifiers(
    clean(read(vim.fs.joinpath(root, "transcript"))),
    uv.os_get_passwd().username,
    uv.os_gethostname()
  )
  if #found > 0 then
    reject("A maintainer identifier reached the transcript")
  end

  return media
end

---@param message string
local function usage(message)
  io.stderr:write(message, "\nusage: nvim -l doc/assets/demo/record.lua [--out DIR] [--rehearse]\n")
  os.exit(2)
end

local function main()
  local out, rehearse = nil, false
  local index = 1
  while arg[index] do
    if arg[index] == "--enter" and arg[index + 2] == "--" and arg[index + 3] then
      return enter(arg[index + 1], vim.list_slice(arg, index + 3))
    elseif arg[index] == "--out" and arg[index + 1] then
      out = vim.fs.normalize(vim.fn.fnamemodify(arg[index + 1], ":p"))
      index = index + 1
    elseif arg[index] == "--rehearse" then
      rehearse = true
    else
      usage("unknown argument: " .. arg[index])
    end

    index = index + 1
  end

  if rehearse and not out then
    usage("--rehearse needs --out")
  end

  local tools =
    { "git", "nix", "tar", "unshare", "script", "bash", "fc-match", "vhs", "ffmpeg", "ffprobe" }
  for _, tool in ipairs(vim.list_extend(tools, PINNED_TOOLS)) do
    if vim.fn.executable(tool) ~= 1 then
      usage(tool .. " is not on PATH")
    end
  end

  -- The session hides /home, so the work directory must be elsewhere.
  local root = assert(uv.fs_mkdtemp(vim.fs.joinpath(uv.os_tmpdir(), "orbit-demo-XXXXXX")))
  local ok, result = xpcall(function()
    if vim.startswith(root, "/home/") or not vim.startswith(uv.os_homedir(), "/home/") then
      reject("The home must be under /home and the temporary directory outside it")
    end

    local copy = vim.fs.joinpath(root, "record.lua")
    assert(uv.fs_copyfile(vim.fs.joinpath(MEDIA, "record.lua"), copy))
    vim.iter(TAPES):each(check_tape)
    local sha = source_commit(rehearse)
    local media = record(root, sha)
    if not rehearse then
      local names = vim.tbl_map(vim.fs.basename, media)
      -- A published file that no tape lists any more goes away with the rest.
      for name, kind in vim.fs.dir(ASSETS) do
        local stale = kind == "file" and (name:match("%.gif$") or name:match("%.png$")) ~= nil
        if stale and not vim.list_contains(names, name) then
          assert(os.remove(vim.fs.joinpath(ASSETS, name)))
        end
      end

      for _, path in ipairs(media) do
        assert(uv.fs_copyfile(path, vim.fs.joinpath(ASSETS, vim.fs.basename(path))))
      end
    end

    return rehearse and ("Rehearsed commit %s; nothing published"):format(sha)
      or ("Recorded from commit %s. Inspect the frames before committing"):format(sha)
  end, function(failure)
    return type(failure) == "table" and failure.rejected or debug.traceback(failure)
  end)
  if out then
    assert(vim.fn.mkdir(out, "p") == 1)
    for name, kind in vim.fs.dir(root) do
      if kind == "file" then
        assert(uv.fs_copyfile(vim.fs.joinpath(root, name), vim.fs.joinpath(out, name)))
      end
    end
  end

  vim.fn.delete(root, "rf")
  if not ok then
    io.stderr:write(result, "; nothing published\n")
    os.exit(1)
  end

  print(result)
end

main()
