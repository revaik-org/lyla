<img src="assets/icon.svg" width="64" height="64" alt="">

# Lyla

A personal assistant for the Mac, Linux and Windows, written in [Blood](https://github.com/anomalyco/blood). Lyla, the assistant, lives in it. She remembers you across conversations, plans your day and reminds you, keeps your to-dos, notes and journal, and starts coding agents in T3 Code. She also runs agents of her own, which plan your day, suggest videos, search the web and check your email and calendar, when you ask or on a schedule. You can also reach her from your phone. You talk to her, and she answers in writing.

## Run it

```sh
./lyla doctor    # what is installed and signed in
./lyla build     # checks, tests and builds, and keeps the last good build
./lyla run
```

A coding agent can do all of it: point T3 Code, Claude Code or Codex at this folder and ask it to follow `SETUP.md`. `./lyla rollback` goes back to the last build that worked. `AGENTS.md` is for coding agents that change the app.

On a Mac you need Blood 0.0.30, Xcode (its Swift builds the listening program), and the `claude` command signed in. For reminders you also need an Apple Development certificate, which Xcode makes for free, and you have to allow notifications the first time you open her. `build.sh` writes the location of `claude` and your `CLAUDE_CONFIG_DIR` into the app, so run it again if either changes.

### On Linux

You need Blood 0.0.30, clang 19 or newer, Rust, wgpu-native v29 and these libraries. On Ubuntu 24.04:

```sh
sudo apt install libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev libharfbuzz-dev \
  libfontconfig-dev libfreetype-dev libdbus-1-dev libasound2-dev pkg-config espeak-ng xdg-utils
wget https://apt.llvm.org/llvm.sh && sudo bash llvm.sh 20 && sudo ln -sf /usr/bin/clang-20 /usr/local/bin/clang
```

Unzip `wgpu-linux-x86_64-release.zip` (or `aarch64`) from the [wgpu-native v29.0.1.1 release](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1), copy its `include/webgpu` to `/usr/local/include/webgpu` and its `lib` files to `/usr/local/lib`, then run `sudo ldconfig`. Then `./lyla doctor`, `./lyla build` and `./lyla run` work as above. The app is the folder `build/lyla`, and `build/lyla/lyla-app` starts it.

### On Windows

You need Blood 0.0.30 (the `windows-x86_64.zip` from its releases), LLVM (`winget install LLVM.LLVM`), Rust, Git for Windows (Lyla runs its agents through its `sh`) and the `claude` command signed in. In PowerShell:

```powershell
.\lyla.ps1 doctor
.\lyla.ps1 build
.\lyla.ps1 run
```

The app is the folder `build\lyla`, and `lyla.cmd` in it starts it. Each release also has the Linux and Windows folders as zips, built by GitHub Actions.

### What works only on the Mac for now

On Linux and Windows, Lyla listens with TinyASR, and notes and the journal open in your text editor instead of inside the window. There is no menu bar, so the shortcuts use Ctrl. Reminders as system notifications, signing in to a Lyla server, and "Keep working when the window is closed" are Mac only. The icons in the dock are plain characters, because the toolkit has no icon set outside the Mac. Windows is built and tested by GitHub Actions but has not been tried by hand yet.

## Talk to her

The first time, she interviews you: your name, your work and day, your goals, and where she can help. She files what she learns, suggests an agent or two, and plans your next morning with you.

Click the orb or press Space, and speak. She answers when you stop talking for two seconds, or at once when you click or press Space again. When you spoke, she also reads the answer aloud: with the Mac's voice, with Windows' own voice, or on Linux with `espeak-ng` if it is installed; Settings, General turns that off. Escape cancels and stops her talking. You can also type. The answer opens in Chat as a new conversation. Space listens there too, unless the cursor is in the text box. Allow the microphone the first time.

[Parakeet](https://github.com/FluidInference/FluidAudio) turns your voice into text on this Mac, so no recording leaves it. The text goes to Claude like a typed message. It understands English and 24 other European languages, and no Indian ones. The model is 600 MB and downloads on the first start if it is not on the Mac yet. The first start after each build also takes up to a minute, while macOS prepares the model.

Or pick TinyASR in Settings, under Hearing. [TinyASR](https://huggingface.co/TelegramMessenger/TinyASR) also runs on this computer and keeps no recording, and it works on Windows and Linux too. It listens in one language, which you pick there: English, Malayalam, Hindi, Tamil, Spanish, French, German or Arabic, or any of its 75 languages by putting the code in `settings.json` as `voice_language`. The first time, it downloads about 40 MB for the language into `~/Lyla/models`. Building it needs Rust.

On Linux and Windows, use Ctrl where the Mac uses Command. In the menu bar, View opens each page with Command 1 to 5, and Settings (Command comma, or the gear) has your account, the phone, the connections and what Lyla remembers. File has New Chat (Shift Command O), Search Chats (Command K), New Note (Command N), New Agent (Shift Command N) and Talk to Lyla (Command L).

## Chat

The list on the left has every conversation, by day. The search looks in their names and in every message. Point at one to pin or delete it. Lyla names a conversation with her first answer, and what she remembers counts in all of them. Enter sends, and Shift Enter starts a new line. She answers one question at a time, and the stop button drops the answer she is working on. Command B hides the list. Messages from your phone have a conversation of their own.

## Notes and journal

Both pages look like the Lyla phone app. Open a note or a day, and write. The app saves every second. The buttons over the text put Markdown marks around the words you picked. The calendar in the journal shows each written day in the colour of its mood, and a click opens that day. Moods, places and photos are kept on the server, so a mood you pick shows there after the next sync. Places show here but change only on the server, and photos only show on the server.

## Models

Settings, Models picks the program Lyla thinks with, and its model: one for the chat and Talk, and one for the agents that look at what she keeps. Claude, Codex, Gemini CLI, Cursor and OpenCode work, each through its own command line tool, installed and signed in on this Mac. Claude and Codex return the answer's shape themselves; the others are asked for it, and may look things up on the web while they think. Agents on the web or in your Google account always use Claude, the only one that can be kept to that one source.

Each program uses the account it is signed in with. To use another Claude Code or Codex account, add it under Accounts on the same page: a name and the folder that account keeps its login in, such as `~/.claude-work` or `~/.codex-work`. Lyla runs that program with `CLAUDE_CONFIG_DIR` or `CODEX_HOME` set to the folder. Then pick the account next to the program. Lyla does not look for accounts by herself.

## Agents

An agent has one job, its own conversation with you, a list of tasks and a schedule. Three are there from the start: Planner, which keeps your day and your to-dos, Videos, which keeps your video ideas, and Research.

An agent with board columns is a desk. Videos is one: its cards sit in the columns Ideas, Shot and Posted, and a card opens a page with its notes, where you move it or delete it. Ask Lyla for another, such as "Make me a gym desk with the columns This week and Done", and it needs no code. The Agents page lists them on the left, with a dot on the ones that have something new.

- To make one, press the plus or tell Lyla: "Watch for new releases of Zig and tell me every Monday." The page also has a morning brief and a weekly review ready to add.
- Write to an agent on its page. It answers there, and Lyla reads its newest report too.
- Settings has its job, its tasks, its schedule and the button that deletes it. To change the job, write what should be different.
- An agent runs when you write to it, when you press Run now, and on its schedule. Up to three work at the same time. A scheduled run that finds nothing new sends no notification.

Each agent sees one thing only, so what is private cannot reach the web:

| It sees | Which is |
|---|---|
| The web | search and web pages. It knows its job, its tasks and its conversation. Videos also knows your video list |
| Gmail and Calendar | your email and calendar, to read |
| What Lyla keeps | your plans, to-dos, notes, journal, videos and what she remembers, without internet |

An agent cannot send, buy, book or post anything. Planner may add and change plans and to-dos, and Videos may add and change videos. Neither can delete them. If you change what an agent sees, it starts over with an empty conversation.

## Your email and calendar

Connect Gmail and Google Calendar on claude.ai, under Settings, Connectors, with the Claude account Lyla uses. Then add Morning brief on the Agents page, or tell her something like "Every morning at 8, tell me which emails need a reply." A notification gives the first line of the report, and you can ask Lyla to write an answer for you to copy.

These agents can search and read, and nothing else. They cannot send, delete, label or draft email, or change your calendar. Links in their reports open only Gmail, Google Calendar and Google Meet.

## Coding agents in T3 Code

With [T3 Code](https://t3.codes) running on this Mac, tell her what you want done: "In my-app, fix the login page on small screens." She writes the task for the agent and shows it. Nothing starts until you press Start, because an agent can change files and run commands. T3 Code on the Agents page lists the open threads of your projects, the ones that wait for you first, and a notification tells you when one she started is done or has a question.

She finds the projects in `~/.t3/projects` by herself. For one somewhere else, say its full path once, or add it to `folders` in `settings.json`. A project without a default model uses the model of its newest thread.

## On your phone

Turn on "Answer my phone" in Settings, under Account and phone, with your Lyla account connected. Then the Lyla screen in the Lyla phone app and website, or `/l` and your message in the server's Telegram bot, talks to her here on this Mac. The server passes the messages on, so it works from any network, and this Mac accepts no connections. When the Mac sleeps, she answers once it wakes. Notifications also reach your Telegram, if the server is connected to it.

- The server keeps those messages, her newest reports and the titles of your T3 threads. It deletes messages after 30 days, and everything at once with "Disconnect Lyla" in the server's settings.
- What she asks before deleting something on the server can be answered on the phone. Starting work in T3 Code can too, once you turn on "Let my phone start T3 work". Whoever is signed in to your server could then run agents on this Mac, so it is off by default.

## When she is closed

Everything runs while her window is open. What came due while she was closed arrives when you open her again. To keep reminders, agents, sync, the phone and T3 Code going with the window closed, from login on, turn on "Keep working when the window is closed" in Settings. From a terminal:

```sh
./background.sh on
./background.sh off
```

With that on, the window takes about three seconds longer to open, because the one in the background has to put its work down first.

To ask one question from the terminal, use `blood run lyla.ask.main -- "What should I shoot next?"`. Close the window first, because an open window does not notice messages added from outside.

## Updates

While her window is open, Lyla asks GitHub for the newest release when she starts and every six hours after that. When there is a new one, she sends a notification, and Settings, under General, shows "Update to" and the version. "Update now" is there at other times too.

The button runs `./lyla update` in the folder the app was built from. That pulls the branch the folder is on, builds, and puts the last good build back if the build fails. When it is done, press Restart. The app remembers that folder, so a copy in Applications updates too: the new build takes the copy's place. If the folder was moved or deleted, the button is not there. Run `./lyla update` in the folder instead, and copy the new build again.

Under Updates, "Update channel" picks Stable or Nightly. Stable follows the releases on the `production` branch. Nightly follows `main`, the newest code, which changes most days and sometimes breaks. Switching changes the branch of the folder at the next update. From a terminal, `./lyla update stable` and `./lyla update nightly` do the same. Each night GitHub also builds `main` for Linux and Windows and puts the zips on the [nightly pre-release](https://github.com/revaik-org/lyla/releases/tag/nightly).

## Give her to someone else

```sh
./build.sh share
```

This makes `build/share/Lyla.zip`, with none of your sign-ins or data in it. The app is signed with your free Apple certificate, because macOS shows reminders only from a signed app. Anyone who has the zip can read the Apple ID email in that signature. The other person needs a Mac with Apple silicon and macOS 15 or later, and [Claude Code](https://claude.com/claude-code) signed in with their own account, which pays for what she thinks. They unpack it, move the server to Applications and open her. Apple has not checked the app, because that takes a paid developer account. So macOS refuses the first time, and they have to press Open Anyway in System Settings, under Privacy & Security.

Everything of theirs lives in their own `~/Lyla`. A Lyla account and T3 Code are optional. For an account, they need an invitation from the owner of that server (Settings, Invitations), or they host their own and put its address in `~/Lyla/settings.json`, as `"server": "https://..."`.

## The same to-dos, notes and journal as your Lyla account

Press "Connect your Lyla account" in Planner, or on the Notes or Journal page, and sign in with your Lyla account. Put the address of your Lyla server in `~/Lyla/settings.json` first, as `"server": "https://..."`. There is no default server. From then on both hold the same to-dos, notes and journal. Lyla looks every two minutes while her window is open, and right after a change of hers. Offline she works on her own copy and catches up later. Plans, videos, agents, the conversations and what she remembers stay on this Mac, unless you turn on the phone link.

- Changes made in both places to one to-do are joined, and so is text added to one journal day. When a note, or the same part of a day, was changed in both, the server's version stays and yours moves to `notes/old` or `journal/old`.
- When she wants to delete something that is on the server, she asks, and only your click deletes it.
- The server sends the reminders for its to-dos, so allow them in the Lyla phone app. Lyla reminds you about the plan, and about to-dos the server does not have yet.
- The journal is kept the same for this month, the last one, and every month you open.
- A note or day you empty here comes back from the server. Delete the note instead.
- Your password goes only to the server. The sign-in is in the macOS Keychain. Disconnect, in Settings under Account and phone, ends it, and your files stay.

For a test, `LYLA_SERVER=http://localhost:3210` points her at a local server. Set `LYLA_HOME` to an empty folder as well.

## What she keeps

Everything is in `~/Lyla`, as files you can read and edit while the app is closed. Set `LYLA_HOME` to use another folder.

| File | Holds |
|---|---|
| `character.md` | who she is and how she talks |
| `settings.json` | the phone switches, T3 Code projects outside `~/.t3/projects`, and the address of a server of your own |
| `threads.json` | the T3 Code threads she started |
| `waiting.json`, `outbox.jsonl` | what waits for your yes, and notifications on their way to Telegram |
| `server.json` | what she and the server last agreed on. Do not edit it |
| `memory.md` | what she knows about you, one fact per line |
| `chats.json` | the conversations, with their names and pins |
| `chats/*.jsonl` | the messages of each. Deleted ones go to `chats/old` |
| `chat.jsonl` | the first conversation, from before there were several |
| `todos.json` | to-dos, with their day, time and repeat |
| `notes/*.md` | notes. Earlier versions and removed notes go to `notes/old` |
| `videos.json` | videos, as ideas, shot or posted |
| `agents.json` | the agents, with their job, tasks and schedule |
| `runs.json` | when each agent last ran, and what went wrong |
| `news/AGENT/*.md` | your conversation with each agent. Files that end in `you.md` are your messages |
| `done/` | what an agent just did, until Lyla files it |
| `journal/YYYY-MM-DD.md` | what you told her about each day |
| `plans/YYYY-MM-DD.json` | the plan for each day |

Each question goes to Anthropic through `claude -p`, with her character, the memory, your to-dos, notes and videos, the past week's journal and plans, her latest reports, the last 40 messages of the conversation, and the names and last messages of your five latest others. It runs without tools, so she cannot touch your files or accounts. The app saves what she answers.

Each run of an agent is a separate `claude -p`. It gets the agent's job, its tasks and the end of its conversation. One on the web can only search and read pages. One on your email and calendar can only read them, through the connectors of your Claude account. One that sees what Lyla keeps has no tools at all.

What an agent opens goes to Anthropic. Its reports stay in `news/`, and the newest go along with your next questions to Lyla. So do the titles of your open T3 Code threads, and the last message of the ones she started.

## The code

| File | Does |
|---|---|
| `state.blood` | what is on screen, and how a click or a message changes it |
| `store.blood` | reads and writes `~/Lyla`, and writes the brief for each question |
| `sync.blood` | keeps to-dos, notes and the journal the same as on the server |
| `brain.blood` | her default character, what agents are told, the answer formats and the `claude` processes |
| `chores.blood` | reminders, and running the agents |
| `threads.blood` | T3 Code: the open threads, and starting one after a yes |
| `phone.blood` | passes messages between this Mac and the server |
| `view.blood` | draws the window: Talk, Agents and Settings |
| `chat.blood` | draws the chat |
| `pages.blood` | draws Notes and Journal |
| `markdown.blood` | reads Markdown and draws it, in the chat, notes, journal and reports |
| `art.blood` | paints the orb and the glow behind it |
| `ears.blood` | talks to the listening program |
| `ears/` | the listening program, in Swift: the microphone and Parakeet. `ears --file speech.wav` hears a file instead |
| `ears-tiny/` | the other listening program, in Rust: the microphone and TinyASR, for every system. `ears-tiny/tinyasr/` is TinyASR's own code, unchanged |
| `main.blood` | the window loop and the background mode |
| `run_loop.c` | lets the background mode show notifications |
| `pen.m` | the large text box, a macOS text view, because Blood 0.0.25 has none that wraps on the Mac |
| `menu.m` | the items in the menu bar, the window's place and the logo |
| `stay.blood` | switches working with the window closed on and off |
| `update.blood` | looks for new releases and runs the update |
| `assets/lyla.icon` | the app icon, a copy of the one in the Lyla phone app |
| `ask.blood` | the terminal version |

The chat's layout follows [T3 Chat](https://t3.chat). The Markdown takes its sizes and spacing from [T3 Code](https://github.com/pingdotgg/t3code) (MIT, Copyright (c) 2026 T3 Tools Inc.).

Check a change with `blood check`, `blood lint` and `blood test`.

## Licence

AGPL-3.0, in `LICENSE`. `NOTICE` lists the code that comes from other projects.
