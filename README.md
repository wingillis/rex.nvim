

https://github.com/user-attachments/assets/47bc945d-6377-4df5-80a6-93bd219fd1b6

# rex.nvim

Code-review comments in Neovim, sent to the coding agent running next to you
in Rex. Comment lines or a selection like a code review,
then paste them all into any agent in your Rex session (claude, codex, pi, …)
with file:line and code context.

## Features

- **Code annotations you send to the agent.** Comment lines or a selection
  like a code review. Then send them all to an agent in the session, with
  file:line and the highlighted code.
- **Inline file:line references.** Drop `path:12-20` into the agent's input
  mid-sentence.

## Requirements

nvim ≥ 0.10 · nvim running inside a Rex session (`REX_SESSION` and `REX_SERVER` set)

## Install

With your plugin manager (e.g. lazy.nvim):

```lua
{ "rawnly/rex.nvim", opts = {} }
```

## Annotations

Each action has a default keymap and a `:Rex` subcommand (subcommands
tab-complete):

| Keymap | Command | Action |
| --- | --- | --- |
| `<leader>ac` | `:Rex comment` / `comment_selection()` | comment the current line / selection; visual `v` keymaps using `comment_selection()` send only that span (the command also takes whole-line ranges: `:5,10Rex comment`) |
| `<leader>al` | `:Rex list` | list comments (float): hover to jump, `⏎` edit, `d` delete |
| `<leader>as` | `:Rex send` | paste all comments into the agent's input |
| `<leader>aS` | `:Rex submit` | send all comments to the agent (auto-submits) |
| `<leader>ai` | `:Rex ref` | reference the current line / selection at the agent's cursor (also takes a range: `:5,10Rex ref`) |

Keymaps are on by default (prefix `<leader>a`) and never override a map you
already set. To bind your own, set `keymaps = false` and map the command:

```lua
require("rex-nvim").setup({ keymaps = false })
vim.keymap.set("n", "<leader>ac", "<CMD>Rex comment<CR>", { desc = "Comment" })
vim.keymap.set("x", "<leader>ac", function() require("rex-nvim").comment_selection() end, { desc = "Comment" })
```

Or call the Lua API directly (`comment_line`, `comment_selection`,
`comment_range(s, e)`, `list_comments`, `send_all{ submit = false|true }`,
`ref_line`, `ref_selection`, `ref_range(s, e)`).
See `:help rex-nvim` for the full reference.

## Writing a comment

Comment text is typed in a small floating buffer, not on the command line,
so `<Esc>` only leaves insert mode: hit it freely, fix a word with `b`, `ciw`,
`diw`, … and carry on. The editor is a normal scratch buffer -- anything that
works in a buffer works here, including `o` for a second line or pasting a
snippet (multi-line comments render as a multi-line callout).

- `⏎` (insert or normal mode) keeps the text
- `q` drops it; so does closing the window any other way (`:q`)
- the window grows with the text, and opens on the existing text when editing

Set `input = "prompt"` to keep `vim.ui.input` instead, e.g. because you have
replaced it with dressing.nvim or snacks.nvim and prefer that.

## Finding the agent

Agents are the other panes in your Rex session whose foreground program is a
known agent (`claude`, `codex`, `pi`, `opencode`, …) or that report a status
to Rex. Sending skips the picker when the target is obvious: the lone agent in
the session, or the single agent in the same tab as nvim. The picker only
appears when two or more agents could plausibly be meant.

The plugin talks to the Rex server directly over its control socket
(`REX_SERVER`) and never spawns the `rex` CLI. Text is sent as a paste event
(bracketed, so multi-line prompts stay in the input box); `submit` then sends
an Enter key event. A dropped connection is reopened on the next call.

## References

`<leader>ai` (or `:Rex ref`) drops just `path:12-20` into the agent's input,
so you can mention code mid-sentence. It never submits.

Comments are ephemeral by design: in-memory only, extmark-tracked (they follow
your edits), cleared after a successful send.

For a pending-comment indicator (`● 3`) in your statusline:
`require("rex-nvim").statusline()`.

## Prompt format

A batch of comments goes out as one plain-text prompt:

```text
Code review comments from my editor:

1. lua/rex-nvim/prompt.lua:5
   <code_context>
   > local M = {}
   </code_context>
   Comment: rename this

2. lua/rex-nvim/init.lua:120-124
   <code_context>
   > local list = comments.list()
   > if #list == 0 then
   >   vim.notify(...)
   … 1 more line omitted
   </code_context>
   Comment: guard the empty case

Please address each comment.
```

The highlighted lines sit inside `<code_context>` tags so they read as code,
not instructions. Only the first three lines of a selection are included; a
longer one gets a `… N more lines omitted` note inside the tags. The last line
is the `closing_instruction` config option.

## Config

```lua
require("rex-nvim").setup({
  prefix = "<leader>a",     -- keymap prefix
  keymaps = true,           -- set false to define your own
  clear_after_send = true,  -- comments are ephemeral by design
  closing_instruction = "Please address each comment.", -- last line of the prompt; "" omits it
  agent_scope = "session",  -- or "tab": only agents in nvim's tab count
  preferred_agent = false,  -- agent to prefer, and to start when none is found
  focus_agent = false,      -- move Rex's focus to the agent after a send
  input = "float",          -- "float": edit comments in a floating buffer; "prompt": vim.ui.input
})
```

`preferred_agent` is a command (`"claude"`, `{ "codex", "--full-auto" }`) or a
table:

```lua
preferred_agent = {
  cmd = "claude",
  split = "right",  -- right | left | below | above
  ratio = 30,       -- percent of the space the agent gets (default 50)
  float = true,     -- a floating pane on that edge instead of a split
  submit = true,    -- submit the message that started it
},
```

With several agents around, the one running `cmd` wins without a picker.
With none (in scope), it starts beside nvim, in nvim's cwd, and the send goes
out as soon as it is ready to take a paste. `submit` only covers that first
send; `:Rex ref` never submits. If the agent exits before it is ready, you get
an error and its pane stays open so you can read why.

## Tests

```sh
nvim --headless --noplugin -u NONE -l tests/run.lua
```
