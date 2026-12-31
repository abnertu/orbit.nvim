-- Act as a `tsc` launcher: print a version, or serve a minimal LSP over stdio.
-- Usage: nvim -u NONE -l fake_tsc.lua <version> --version|--lsp [--stdio]
local version, mode = arg[1], arg[2]
if mode == "--version" then
  io.stdout:write("Version " .. version .. "\n")
  return
end

-- The streams of libuv keep CRLF on Windows, which io.read and io.write change.
local input, output = assert(vim.uv.new_pipe()), assert(vim.uv.new_pipe())
assert(input:open(0))
assert(output:open(1))
local bytes, closed = "", false

local function handle(message)
  if message.method == "exit" then
    closed = true
  elseif message.id ~= nil and message.method then
    local result = vim.NIL
    if message.method == "initialize" then
      result = {
        capabilities = vim.empty_dict(),
        serverInfo = { name = "fake-tsc", version = version },
      }
    end

    local body = vim.json.encode({ jsonrpc = "2.0", id = message.id, result = result })
    output:write("Content-Length: " .. #body .. "\r\n\r\n" .. body)
  end
end

input:read_start(function(failure, chunk)
  if failure or not chunk then
    closed = true
    return
  end

  bytes = bytes .. chunk
  while true do
    local size, start = bytes:match("^Content%-Length: (%d+)\r\n\r\n()")
    if not size or #bytes < start - 1 + tonumber(size) then
      return
    end

    local finish = start - 1 + tonumber(size)
    local payload = bytes:sub(start, finish)
    bytes = bytes:sub(finish + 1)
    handle(vim.json.decode(payload))
  end
end)

vim.wait(60000, function()
  return closed
end, 10)
