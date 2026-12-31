# Run Orbit development tools and checks on Linux and Windows.
[windows]
set shell := ["pwsh.exe", "-NoLogo", "-NoProfile", "-Command"]

# List the recipes.
default:
    @just --list

# Format Lua files with the project StyLua configuration.
format:
    nvim --headless -u NONE -l scripts/stylua.lua --verify . .luacheckrc

# Check Lua formatting without writing files.
check-format:
    nvim --headless -u NONE -l scripts/stylua.lua --check . .luacheckrc

# Check the format, lint and relative links of the other languages, and lint Lua.
[unix]
check-files:
    scripts/check-files.sh

# Format the files that are not Lua.
[unix]
format-files:
    scripts/check-files.sh --fix

# Run check-format, check-files, schema and test.
[unix]
check: check-format check-files schema test

# Lint Lua files with the project Luacheck configuration.
lint:
    luacheck . .luacheckrc

# Run the offline test suites and the startup smoke test. A pattern selects suites by path.
test pattern="":
    nvim --headless -u NONE -l scripts/test.lua test {{ pattern }}

# Run the live suites with real plugins and tools. They need network and installed tools.
live pattern="":
    nvim --headless -u NONE -l scripts/test.lua live {{ pattern }}

# Check the generated schema, the reference of commands and keys, and settings validation.
schema:
    nvim --headless -u NONE -l scripts/test.lua schema
