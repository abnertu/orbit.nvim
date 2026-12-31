# Startup and performance

This test measures the default start of Neovim and a repeated module setup. CI runs it on Linux and Windows.

## Baseline

Run `just test startup_performance` from the repository root.

The Lua fixture launches five clean Neovim processes and five processes that evaluate the public `init.lua`.
It prints minimum, median and maximum wall-clock startup durations.
It also runs 50 unchanged `orbit.setup()` calls and prints their median, 95th percentile and maximum duration.

The limits are wide: 50 times the median of a clean start plus 5 seconds for a start, and 2 seconds for a repeated setup.
They catch a stuck process, or a default start that waits for the network. They catch no small loss of speed.
To judge a change, compare runs on the same host with the same Neovim version.

## Required ownership checks

- Initial setup must not import Lazy, the icon plugin or the Git signs plugin while plugin loading is off.
- Repeated setup must not add a second diagnostic or startup autocommand.
- The measurement runs in Neovim Lua, without Python.
- Real external plugin imports belong in the live suites.

## Limits

This test measures a start without a UI, not an interactive session.
The live startup suite loads the real plugins with an attached UI.
