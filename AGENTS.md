# Working on Lyla

For coding agents that change this app. The setup steps are in `SETUP.md`. The plans for the open source release, the module split and the new name (Tend) are in `docs/open-source-plan.md`.

## Layout

Everything in `*.blood` is in `namespace lyla`, so `main.blood` is `lyla.main`.

| File | Does |
|---|---|
| `state.blood` | what Lyla holds while she runs, and how each click or keystroke changes it. Touches no file or process |
| `main.blood` | the window loop. `on` and `draw` stay pure; files and the model are handled between frames. Also the background mode and the lock that lets only one Lyla hold the conversation |
| `store.blood` | reads and writes the plain files in `~/Lyla`, and writes the brief for each question |
| `sync.blood` | keeps to-dos, notes and the journal the same here and on the server |
| `brain.blood` | one process per question, the default character, the first talk, what agents are told and the answer schemas |
| `providers.blood` | the programs Lyla can think with (Claude, Codex, Gemini CLI, Cursor, OpenCode), their commands, and which one runs the chat and each agent |
| `voice.blood` | reads answers to spoken questions aloud: `say` on the Mac, System.Speech on Windows, `espeak-ng` on Linux |
| `chores.blood` | reminders, and running agents when asked or due. Writes only `alerted`, `runs.json`, `news/` and `done/` |
| `threads.blood` | T3 Code's coding agents through the `t3` command |
| `phone.blood` | passes messages between the server and this Mac. This Mac asks the server, so nothing listens for connections |
| `view.blood` | the window: Talk (home), the dock, Agents with their desk boards and card pages, Settings, and the small blocks (`card`, `button`, `item` and the rest) |
| `chat.blood` | the chat, laid out like T3 Chat |
| `pages.blood` | Notes and Journal, laid out like the Lyla phone app |
| `markdown.blood` | reads Markdown with Blood's `md` and draws it with T3 Code's sizes |
| `art.blood` | paints the glow and the orb as pictures, because the toolkit has two-colour gradients only |
| `ears.blood` | talks to the listening program: `ears` (Parakeet, Mac only) or `ears-tiny` (TinyASR, every system), as Settings picks |
| `stay.blood` | the "keep working when the window is closed" switch, which runs `background.sh` |
| `update.blood` | asks GitHub for the newest release every six hours, and the Update button, which runs `./lyla update` |
| `ask.blood` | the terminal version: `blood run lyla.ask.main -- "Plan my day"` |
| `lyla_tests.blood` | the tests |
| `package.blood` | package, pinned toolchain, capabilities, dependencies and the C and Objective-C sources |

Outside Blood: `ears/` is the Swift listening program, `ears-tiny/` is the Rust one with TinyASR (`cargo test` there), `menu.m` is the menu bar and window place, `pen.m` is the large text box, and `run_loop.c` lets the background mode show notifications. `build.sh` makes the app, `background.sh` registers the background process with launchd, and `lyla` wraps both.

On Linux and Windows, `host_other.c` stands in for `menu.m`, `pen.m` and `run_loop.c`: no menu bar, no native text box, and pictures read from `pictures/*.rgba` beside the program. `scripts/pictures.swift` draws those from the SVGs on a Mac; run it again when an SVG in `assets/` changes. `scripts/build-linux.sh` and `scripts/build.ps1` make the app folder, `lyla.ps1` is the Windows `lyla`, and `.github/workflows/build.yml` builds all three systems. `nightly.yml` builds `main` each night onto the `nightly` pre-release. `s.system` is "mac", "linux" or "windows", and the few places that differ test it.

## Build and test

- `./lyla build` runs `blood check`, `blood lint`, `blood test` and `./build.sh`, and keeps the last build that worked in `build/last-good/`.
- `blood check`, `blood lint` and `blood test` each work alone. `./lyla test` is `blood test`.
- `./lyla rollback` puts the last good build back.
- Run all three checks before you say a change is done. Add a `test` in `lyla_tests.blood` for new logic in `state.blood` or `store.blood`.

## House rules

- Check each change to a page against `docs/ui-checklist.md`: its loading, empty, error, overflow and loaded states.
- Copy the owner reads is plain English: short sentences, no jargon, no marketing words. Match the tone of `README.md`.
- Comments explain why, not what. Each file starts with a `///` comment saying what it is for. Keep it true when you change the file.
- The privacy split. Each agent has exactly one source: `web`, `google` or `you` (what Lyla keeps). Never give an agent two, and never widen what a source can reach. The chat that talks to the owner knows everything and has no tools. Agents on the web or in Google always run on Claude, because only Claude can be kept to that one source (`agent_brain` in `providers.blood`). See the top of `brain.blood`.
- Anything that deletes the owner's data waits for a yes card that the owner clicks. Agents may add and change, never delete. Deleted chats and old note versions move to `old/` folders instead of going away.
- Only talk to T3 Code through the `t3` command, as `threads.blood` does. Nothing starts in T3 Code before the owner presses Start.
- `state.blood` and `draw` stay pure. File and process work happens in `main.blood` between frames.
- Keep `~/Lyla` plain files the owner can read and edit. Write a file in one step, as `store.blood` does, so the other Lyla process never reads half of it.

## The planned module split

A desk is an agent with board columns. Its cards live in `~/Lyla/desks/<name>.json`, and `board` and `card_page` in `view.blood` draw every desk, so a new desk needs no code: ask Lyla for one. The app will still split into core, kit, code modules and a host layer for each system, with personal code changes only in `modules/`. That split is not done yet. Read "Core and modules", "Component kit" and "Agent pipeline" in `docs/open-source-plan.md` before a large change.

## Blood pointers

Facts taken from this repository's code. Blood 0.0.30.

1. Functions are `pub fn` or `priv fn`. `priv fn unit(x: f32) -> f32 { std.f32.clamp(x, 0.0, 1.0) }`.
2. Effects a function uses go in `needs { ... }`, errors it can raise in `fails { ... }`: `-> Thought needs { std.sys.Process, std.sys.Clock } fails { std.sys.IoError }`.
3. `?` passes an error up, and `try expr` turns it into a value to test: `if (try std.json.decode<Line>(text)) is .Ok(line) { ... }`.
4. `x is .Some(v)` tests an enum case and binds its value, inside an `if`. Enum cases are written with a leading dot: `.Some(t)`, `.New`.
5. Enums carry values: `pub enum Open { New, Code, One(str) }`.
6. A function that changes its argument takes `mut s: State`, and the caller writes `mut` too: `say(mut s, "...")`.
7. `move` hands a value over, as in `match move going { ... }` and `defer let_go(move lock)`. Call `.clone()` when you still need the original: `cmd.cwd = dir.clone()`.
8. Lists you push to are declared `Vec<str>`: `let out: Vec<str> = []`, then `out.push(...)`.
9. Strings interpolate with `$name` and `${expr}`: `"Change my agent \"${s.agents[i].name}\". $clean"`.
10. Closures are `{ a => a.board == board }`.
11. The UI is built with nested builders that take a name, a `ui.Box` and a closure: `v.row("head", ui.Box { h: .Fixed(46.0), align: .Center }) { mut v => ... }` and `v.col(...)`.
12. Tests are `test "what it checks" { ... assert cond }` blocks. Native code comes in as `pub extern service Pen { ... }`, with the C symbols listed in `package.blood`.
