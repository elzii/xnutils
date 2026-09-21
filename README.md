# XNUTILS

> WIP collection of swift based utilities for macOS CLI based tooling. 

## 🎯 Goal(s)
- [x] Provide a collection of utilities that can be used in shell scripts, automations, and other CLI based workflows.
- [x] Focus on providing useful information about the system, applications, and windows in a format that is easy to parse and use in other tools.
- [x] Provide a foundation for building more complex CLI tools in the future.
- [x] Everything should have a `--json` output option for easy parsing in other tools (RayCastle, Hammerspoon, etc).


*NOTE*: This cultivated a singular app named `ListOSWindows`, which primarily deals with listing available windows, showing their:

- Window Title
- Window ID
- Process ID
- Application Name

Paired with `hammerspoon` or `RayCast` is incredibly powerful for automating window management and application switching on macOS, or even within terminals like kitty.


### ❗ Important Notes

- You need to add the executable to the "Accessibility" section of the "Privacy & Security" settings, and enable Keyboard Shortcuts -> Mission Control -> Ctrl+<1..9> for the app to work correctly.
- Compile `procargs.c` with `gcc --std=c99 -o procargs procargs.c` and place the resulting `procargs` executable in your PATH



### `ListOSWindows` Usage 

> This is also available when you pass `--help` as an argument to the executable.

**Options:**
```
  --no-header               Omit the column headers and divider line.
  --tsv                     Output as Tab-Separated Values instead of padded columns.
  --json                    Output as a formatted JSON array. Mutually exclusive with --tsv.
                            Automatically excludes windows with empty titles.
  --hide-empty-title        Omit rows with empty window titles in standard/TSV output.
                            Retains exactly one row per app if the app ONLY has empty-titled windows.
  --columns <csv>           Comma-separated list of columns to display.
                            Default (Standard): pid,app,win_title
                            Default (JSON): win_id,pid,app,win_title
```

**Actions (Bypass standard output):**
```
 --completions <shell>           Outputs shell completions for 'bash' or 'zsh'.
 --get-window-ids-by-pid <PID>   Output window IDs for a specific PID (one per line).
 --focus-app-by-pid <PID>        Focuses the application by its PID.
 --focus-app-by-grep <STR>       Fuzzy matches app name or window title and focuses it.
 --switch-to-workspace <1-9>     Simulates Ctrl+[Number] to switch Virtual Desktops.

```

^ *Requires Mission Control shortcuts enabled in System Settings to be Ctrl-{1..9}*

**Available Columns:**
```
 win_id    The global CoreGraphics Window ID.
 pid       The Process ID owning the window.
 ppid      The Parent Process ID (resolved via ps).
 app       The Application Name.
 win_title The specific Window Title.
```


### 🔗 Related Projects

- [mas](https://github.com/mas-cli/mas) - A command-line interface for the Mac App Store, allowing you to search, install, and manage apps directly from the terminal.
- [m-cli](https://github.com/rgcr/m-cli) - A Swiss Army knife for macOS, providing a wide range of command-line utilities for managing various aspects of the system, from network settings to app management.
- [macnotesapp](https://github.com/RhetTbull/macnotesapp) - A command-line tool for managing Apple Notes, allowing you to create, read, update, and delete notes directly from the terminal.
- [trash](https://github.com/sindresorhus/macos-trash) - A simple command-line utility for moving files to the Trash on macOS, providing a safer alternative to `rm` for deleting files.
- [yabai](https://github.com/asmvik/yabai) - A tiling window manager for macOS that allows you to manage your windows in a more efficient and organized way, with support for scripting and automation.
```
