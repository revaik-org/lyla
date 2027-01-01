# Lyla open source plan

As of 2027-01-01.

## Where Lyla is today

Lyla works as a Mac assistant, but every new ability has meant new code in the app, and that stops it from growing into a general tool.

What works:

- Chat and voice input. Parakeet turns speech into text on the Mac, and Claude answers through `claude -p` on the owner's subscription.
- Memory, to-dos, notes, journal and a daily planner, synced with the Lyla server, website and phone app.
- Agents with one job, one source (web, Google, or what Lyla keeps) and a schedule.
- Work handed to coding agents in T3 Code, after a yes.

Where it hits limits:

- The Plan and Videos boards are hard-coded (`board == "plan"`, `board == "videos"`). A gym coach would need new code.
- Board items open nothing. Clicking one shows its title and one line.
- T3 results show only as one line under Agents and a notification, never in the chat that asked for them.
- Replies are text only. Each question starts a new `claude -p` process, which costs seconds before any answer arrives.
- The model is fixed to Sonnet in `brain.blood`. There is no setting and no other provider.
- It runs only on macOS.

## Goal

Release Lyla as an open source personal assistant that anyone can install, use every day, and reshape for themselves with a coding agent.

- **Install and use.** The app ships with the basics every person needs: talk and chat, memory, to-dos, notes, journal, a daily and weekly planner, and an inbox brief from email and calendar.
- **Build on it.** Anything specific to one person, such as a video planner or a gym coach, is a module that a coding agent builds from a kit of blocks. T3 Code is the recommended way to make changes, and Claude Code or Codex work directly too.
- **Own the data.** The sync server, web app and phone app are open source too, so people can host them on their own servers with their own databases.
- **Run anywhere.** macOS stays the main platform, with Windows next for colleagues, and Linux after it.

The product needs a name of its own. Lyla stays the assistant's name inside it.

## Names

Decided: **Lyla** is the name of the product and of the assistant, and the mascot stays. The repository is `revaik-org/lyla`. The table below is the earlier shortlist. Where later sections say Tend, read Lyla.

Earlier recommendation: **Tend** for the product, **desks** for modules. None of these names has been checked for trademarks, domains, the GitHub organisation or app store listings yet.

Product name candidates:

| Name | Why it fits | Concern |
| --- | --- | --- |
| Tend (recommended) | You tend a life: days, plans, habits. Short, a verb, easy to say | Common word, so search results are crowded |
| Keel | What keeps a boat steady and on course | Less obvious for a newcomer |
| Almanac | A yearly book of plans, dates and useful facts | Long, sounds like a reference book |
| Hearth | The centre of a home | Used by several existing products |

Names for the parts, using Tend:

| Part | Name | Example |
| --- | --- | --- |
| The desktop app | Tend | Tend for Mac, Tend for Windows |
| The assistant | Lyla, renameable by each owner | "Lyla, plan my week" |
| A module: agent, board and pages | Desk | Video desk, Gym desk |
| The component kit | Tend Kit | Board, Item page, Form |
| The OS layer | Host | `host/mac`, `host/win`, `host/linux` |
| The sync server and web app | Tend Server | Self-hosted at your own address |
| The phone app | Tend for iPhone, Tend for Android | |
| The control command | `lyla` | `lyla desk new gym` |
| The first-launch interview | First talk | |
| The brief on opening | Today | |

A desk is a module in the docs and the code. "Desk" is what owners see: each one has someone working at it, with a job, a board and pages.

## Core and modules

The app splits into a core that the project maintains and modules that each owner's coding agent writes, so every install can take updates without merge conflicts.

```mermaid
flowchart TB
    M["Modules<br/>Personal, on the owner's own branch<br/>Videos · Gym coach · Your next module<br/><i>A coding agent changes only this layer</i>"]
    K["Kit<br/>Documented blocks, the same on every system<br/>Board · Item page · Form · Schedule picker · Stat"]
    C["Core<br/>Maintained upstream; starts each agent with only its one source<br/>Chat and voice · Memory · To-dos, notes, journal · Planner · Inbox brief · Agent runner · Sync"]
    H["Host<br/>One interface, one file per system<br/>macOS · Windows · Linux"]
    M -- built from --> K
    K -- runs on --> C
    C -- only the core calls the OS --> H
```

A module declares its agent (job, one source, schedule), its board and pages built from kit blocks, and its data files. Videos moves out of the core first: if it works as a module, the module API is real.

## Component kit

Modules build their screens from a documented kit, the way apps are built from a shadcn-style component library, so a gym coach needs no new UI code.

The small blocks already exist in `view.blood`: `card`, `button`, `round`, `item`, `group`, `setting`, `part`, `face`, `choice`, the composer and the Markdown view. The kit adds larger blocks on top:

| Block | What it shows | First used by |
| --- | --- | --- |
| Board | Items as a list, a kanban or a log, with columns defined in data | Videos (kanban), gym log |
| Item page | An item's title, fields, Markdown notes and a short chat about it | Every board |
| Form | Fields a module asks for, such as height or goals | Gym coach setup |
| Schedule picker | When an agent runs | Every agent |
| Stat | One number with its label and trend | Gym progress, posting streak |

Item pages fix the current problem where clicking a board item shows nothing new. Every block documents its inputs in one reference that ships with the app, so coding agents use the blocks instead of drawing their own.

## Agent pipeline

Every install ships with what a coding agent needs to change the app safely, and a bad build never leaves the owner without an assistant.

1. `AGENTS.md` explains the layout, the module API, the kit reference and a Blood language reference. It states the rules: change only `modules/`, and never weaken the privacy split.
2. A scaffold command, `lyla desk new gym`, writes an empty module that already builds.
3. The build loop runs `blood check`, `blood test` and the build script, then relaunches the app.
4. Rollback keeps the last build that worked. If a new build fails or crashes at launch, the app switches back to it by itself.

T3 Code is the recommended way in: the owner asks for a change, and a T3 thread edits the local code and runs the loop. Claude Code and Codex follow the same `AGENTS.md`. Personal modules live on the owner's own git branch, so updates to the core merge in without touching them.

## Providers

Lyla supports every provider T3 Code supports, by porting T3 Code's provider layer (MIT) into Blood, so it thinks without needing T3 Code installed.

T3 Code's model catalogue on this Mac (checked 2027-01-01) lists these drivers: Codex, Claude, Cursor, OpenCode, Antigravity (Gemini), Kiro, Pi, Muse and FX.

- **One interface, one driver per provider.** A driver takes the prompt, the system prompt, the answer's JSON schema, the model and a tool policy, and returns streamed text and a structured result. T3 Code's drivers are TypeScript, so each one is ported by hand, with the MIT notice kept.
- **A model catalogue** in the same shape as T3 Code's (defaults, profiles and models per provider), shipped with the app and updatable without a rebuild.
- **Settings** choose the provider and model for the chat, a default for agents, and an optional model per agent. A status panel shows which provider CLIs are installed and signed in.
- **The privacy split decides what a provider may run.** An agent limited to one source needs a provider that can restrict its tools, as Claude Code does with `--tools` and `--strict-mcp-config`. Each driver declares what it can restrict. A provider that cannot restrict tools runs the chat and "you" agents only, never web or Google agents.
- **Google agents need Claude for now,** because the Gmail and Calendar connectors belong to a claude.ai login. A Google connection of Lyla's own would lift that later.
- **Order:** Claude (exists), Codex, OpenCode, Antigravity, Cursor, then the rest.

Not chosen: running Lyla's thinking through `t3 thread start --wait --output-schema`. It would give every provider at once, but it makes T3 Code a requirement, fills T3 Code with one thread per question, and cannot limit an agent to one source.

## Setup and control scripts

A coding agent can install the whole app from the repository's documentation, so setting up means pointing T3 Code at the repo and saying "set this up".

- **`SETUP.md`** is written for coding agents: what to install, in what order, how to check each step, and what to ask the owner.
- **`scripts/setup`** (`setup.sh` on macOS and Linux, `setup.ps1` on Windows) installs the pinned Blood toolchain and the platform's build tools, downloads the speech model, builds the app, creates the data folder and opens the app.
- **A control command** for daily work on the app:

| Command | What it does |
| --- | --- |
| `build` | Checks, tests and builds the app |
| `run` | Starts the app from the last good build |
| `doctor` | Checks the toolchain, the provider CLIs and their sign-ins |
| `desk new <name>` | Writes an empty module that already builds |
| `rollback` | Returns to the last build that worked |
| `update` | Takes the newest core, rebuilds, and rolls back if the build fails |
| `logs` | Shows what the app and its agents did recently |
| `background on` / `off` | Keeps reminders and agents running while the window is closed |

The command gets the product's name (see Names). It replaces today's `build.sh` and `background.sh`.

## Onboarding interview

The first launch is a spoken or typed interview, and it ends with a configured assistant instead of an empty one.

1. Lyla introduces herself and asks the owner's name and how they want to be addressed.
2. Work, daily routine, goals, and what the owner wants help with.
3. Providers: which CLIs are signed in, and which model to use for the chat. `doctor` runs in the background and Lyla reports what is missing.
4. Connections: Gmail and Google Calendar, the phone app, a server of one's own, T3 Code.
5. Desks: the basics turn on by themselves. Lyla suggests extra desks from the answers, such as a video planner for someone who posts videos, and builds them after a yes.
6. The first morning brief is scheduled, and Lyla summarises what she now knows, for the owner to correct.

Everything learned goes into memory, where the owner can read and change it later in Settings.

## Voice and the daily brief

Opening Lyla should start a spoken brief of the day, and answers should be spoken back sentence by sentence instead of arriving as one block of text.

The brief combines what is now spread across tabs:

- emails that need something today, and what each one asks
- today's plan and calendar, with the details for each item
- what agents found and what T3 Code finished overnight

Three ways to add spoken replies:

| Option | How it works | Trade-off |
| --- | --- | --- |
| Streaming pipeline (recommended) | Local speech-to-text, Claude streaming, each sentence spoken by the system voice | Fast replies need the Claude API with an API key instead of `claude -p` on the subscription |
| Speech-to-speech model | Gemini Live or OpenAI Realtime in front, calling Lyla's data as tools | Sends to-dos, memory and email summaries to a second provider |
| Local speech models | Text-to-speech running on the computer | High CPU use; ruled out for now |

The system voices are free and local on macOS and Windows. A paid voice service can replace them later.

## Windows and Linux

Blood's UI toolkit already has native Windows and Linux backends, so most of Lyla's roughly 7,000 lines of Blood carry over. On Windows it uses Win32, Direct3D 12 and DirectWrite; on Linux, Wayland or X11 with Vulkan. The Mac-only parts are a known list:

| Part | On the Mac today | On Windows and Linux |
| --- | --- | --- |
| Listening (`ears`) | Swift with Parakeet on CoreML | A second program with the same line protocol, for example Parakeet through sherpa-onnx |
| Text box and menu bar | `pen.m` and `menu.m`, about 360 lines of AppKit | Blood's own text field and an in-window menu |
| Icons | SF Symbols in about 16 places; Windows shows "•" for unmapped ones | One shipped icon set for all three, such as Lucide |
| Shell calls | `/bin/sh` for T3 calls, `/usr/bin/curl` for sync, `osascript` for sign-in | Direct process calls, and a sign-in screen inside Lyla |
| Running in the background | launchd through `background.sh` | Task Scheduler on Windows, a systemd user service on Linux |
| Packaging | `build.sh` makes a `.app` with Xcode tools | An installer or zip on Windows, an AppImage or tarball on Linux |

One rule keeps modules portable: no OS-specific code outside a `host/` folder that has `mac`, `win` and `linux` files behind one interface.

Status in 0.2.0: Lyla builds and runs on Linux (tested under X11 in Docker, arm64 and x86_64) and builds on Windows in GitHub Actions. Listening is TinyASR in `ears-tiny/`, not sherpa-onnx. The text box is Blood's single-line field, and notes and the journal open in an outside editor. Still Mac only: notifications, the server sign-in and the background mode. Icons are still SF Symbol names.

Not yet verified:

- Lyla on a real Windows machine: the window, the microphone and the agents through Git's `sh`
- whether the `t3` command runs on Windows

## Sync, web, mobile, self-hosting

The server repository already has `web`, `mobile` and `apps`, and Lyla's settings already accept the address of a Lyla server of one's own, so self-hosting is mostly packaging and documentation.

- **One monorepo** with `mac/`, `web/`, `mobile/`, `sync/`, `modules/` and `docs/`.
- **Sync server** that people run on their own machine or cloud, with its database chosen in configuration.
- **Web app** served by the same server.
- **Phone app** pointed at that server in its settings, like the desktop app.
- **Guide** that takes someone from an empty server to a working phone and desktop pair.

## License

AGPLv3 for everything, with a contributor license agreement (CLA) from the first outside contribution.

- AGPLv3 suits the sync server: anyone who runs a changed copy as a service has to share their changes.
- It works for the desktop apps.
- The App Store conflicts with GPL-family licenses, because Apple's terms add restrictions those licenses forbid. VLC was pulled for this in 2011. As the only copyright holder, the project can still publish its own builds; the CLA keeps that right once others contribute.
- T3 Code's code is MIT. Reusing parts of it inside an AGPL project is allowed, as long as the MIT notice stays.

## Risks

The largest risk is that coding agents barely know Blood, which is at version 0.0.25.

| Risk | Effect | Response |
| --- | --- | --- |
| Agents barely know Blood | Modules written by agents fail to build or look wrong | Ship a full Blood reference and the kit reference in `AGENTS.md`; keep `blood check` and tests in the build loop |
| Blood changes between early versions | Personal modules break after an update | Pin the toolchain per release; note breaking changes in release notes |
| Every install becomes a fork | Owners cannot take updates | Core and modules split; modules on the owner's own branch |
| A module bypasses the privacy split | Private data reaches the web | The core starts each agent with only its declared source's tools |
| A bad build at night | No assistant in the morning | Automatic rollback to the last build that worked |
| No Windows code-signing certificate | SmartScreen warns on first launch | Buy a certificate before wide release to colleagues |
| App Store and AGPL | Other people's builds cannot ship there | CLA; the project publishes the store builds itself |

## Roadmap

The core and modules split is the first large step, because the kit, the agent pipeline and the Windows version all depend on where that line falls.

```mermaid
flowchart LR
    S1["1. Windows build check<br/>Build today's Lyla on Windows and list what breaks<br/>◆ A list of fixes"]
    S2["2. Core and modules<br/>Split the core from modules; Videos becomes module one<br/>◆ Videos runs as a module"]
    S3["3. Kit<br/>Boards defined in data; item pages with notes and chat<br/>◆ Gym coach with no new UI"]
    S4["4. Agent pipeline and setup<br/>AGENTS.md, SETUP.md, the lyla command, rollback<br/>◆ T3 Code sets up a fresh Mac from the repo"]
    S5["5. Windows version<br/>OS code behind one interface; installer for the team<br/>◆ Colleagues use it daily"]
    S6["6. Self-hosting, release<br/>Monorepo and sync server guide; AGPLv3 with a CLA<br/>◆ A stranger self-hosts it"]
    S1 --> S2 --> S3 --> S4 --> S5 --> S6
```

Each ◆ is the gate before the next step. Alongside the six steps, these ship whenever they are ready:

- the provider layer, one driver at a time, with provider and model settings (Codex first)
- First talk, the onboarding interview
- T3 results in the chat
- spoken replies and the Today brief

No dates are set yet.

## Status on 2027-01-01

| Part | State |
| --- | --- |
| Provider layer: Claude, Codex, Gemini CLI, Cursor, OpenCode | Built. Claude and Gemini CLI tested for real; Codex and OpenCode only against stand-ins, because they are not installed here; Cursor needs a sign-in |
| Providers that speak ACP: Antigravity, Kiro, fx, Muse, and Pi's RPC mode | Not started. They need a JSON-RPC session over stdio, not one command |
| Settings, Models | Built: program and model for the chat, and for agents that see what Lyla keeps |
| Setup and control: `lyla`, `SETUP.md`, `AGENTS.md`, `scripts/setup.sh` | Built. `scripts/setup.ps1` is a placeholder |
| First talk | Built |
| T3 Code results in the chat that asked | Built |
| Desks and the generic board with card pages | Built. Videos migrated to the first desk |
| Spoken replies | Built with the Mac's `say`, after the whole answer arrives |
| Today brief, streaming replies | Not started |
| Code module split, `host/` layer, Windows and Linux | Not started |
| Tend Server, self-hosting, release, rename | Not started |

## Open decisions

- [ ] Product name: Tend, or another candidate, after a trademark and domain check.
- [ ] Whether "desk" is the right word for modules.
- [ ] Which providers after Codex, and whether all nine are needed for the first release.
- [ ] Voice replies through the Claude API with an API key (fast, paid per use), or through `claude -p` on the subscription (slower).
- [ ] Whether agents may add board columns by themselves, or every board change waits for a yes.
- [ ] Whether the modules shipped with the app, such as Videos, share a folder with personal modules or sit in their own.
- [ ] Whether personal modules live on a git branch of the app, or in a folder outside the repo that the app loads.
- [ ] A Windows machine or VM for the one-day build check.
- [ ] When to buy a Windows code-signing certificate.
