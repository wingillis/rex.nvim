local prompt = require("rex-nvim.prompt")

T.test("prompt: single comment, default closing instruction", function()
  local s = prompt.format({
    { comment = { file = "/tmp/x.py", start_line = 5, end_line = 5, text = "rename to double" },
      snippet = { "def f(x): return x*2" } },
  }, {})
  local expected = table.concat({
    "Code review comments from my editor:",
    "",
    "1. /tmp/x.py:5",
    "   <code_context>",
    "   > def f(x): return x*2",
    "   </code_context>",
    "   Comment: rename to double",
    "",
    "Please address each comment.",
  }, "\n")
  T.eq(s, expected)
end)

T.test("prompt: multiple comments numbered, snippet capped at 3 lines with a truncation note", function()
  -- header_context is a stale option that must stay ignored (no git context).
  local s = prompt.format({
    { comment = { file = "a.rs", start_line = 1, end_line = 9, text = "c1" },
      snippet = { "l1", "l2", "l3", "l4", "l5" } },
    { comment = { file = "b.rs", start_line = 2, end_line = 3, text = "c2" },
      snippet = { "x", "y" } },
  }, { header_context = "repo: demo, branch: main" })
  T.ok(s:find("Code review comments from my editor:\n", 1, true) == 1)
  T.ok(not s:find("repo: demo", 1, true), "git context must not be included")
  T.ok(s:find("1. a.rs:1-9", 1, true))
  T.ok(s:find("   <code_context>\n", 1, true))
  T.ok(s:find("   > l3", 1, true))
  T.ok(not s:find("> l4", 1, true), "snippet must cap at 3 lines")
  T.ok(s:find("   … 2 more lines omitted\n   </code_context>", 1, true), "truncation is called out")
  T.ok(s:find("2. b.rs:2-3", 1, true))
  T.ok(s:find("   Comment: c2", 1, true))
  T.ok(s:find("Please address each comment.", 1, true))
end)

T.test("prompt: truncation note is singular for one omitted line", function()
  local s = prompt.format({
    { comment = { file = "a.rs", start_line = 1, end_line = 4, text = "c" },
      snippet = { "l1", "l2", "l3", "l4" } },
  }, {})
  T.ok(s:find("   … 1 more line omitted", 1, true))
  T.ok(not s:find("1 more lines", 1, true))
end)

T.test("prompt: no snippet means no empty code_context tags", function()
  local s = prompt.format({
    { comment = { file = "a.rs", start_line = 1, end_line = 1, text = "c" }, snippet = {} },
  }, {})
  T.ok(not s:find("code_context", 1, true))
  T.ok(s:find("1. a.rs:1\n   Comment: c", 1, true))
end)

T.test("prompt: a multi-line comment stays one indented item", function()
  local s = prompt.format({
    { comment = { file = "a.rs", start_line = 1, end_line = 1, text = "first\nsecond" }, snippet = {} },
  }, { closing_instruction = "" })
  T.eq(s, table.concat({
    "Code review comments from my editor:", "", "1. a.rs:1", "   Comment: first", "   second", "",
  }, "\n"))
end)

T.test("prompt: closing_instruction is configurable, empty disables it", function()
  local item = { comment = { file = "a.rs", start_line = 1, end_line = 1, text = "c" }, snippet = {} }
  local custom = prompt.format({ item }, { closing_instruction = "Fix these, then run the tests." })
  T.eq(custom:match("[^\n]+$"), "Fix these, then run the tests.")
  T.ok(not custom:find("Please address each comment", 1, true))

  local none = prompt.format({ item }, { closing_instruction = "" })
  T.ok(not none:find("Please address each comment", 1, true))
  T.eq(none, table.concat({ "Code review comments from my editor:", "", "1. a.rs:1", "   Comment: c", "" }, "\n"))
end)

T.test("prompt: comments use the same short location as references (no snippet)", function()
  local s = prompt.format({
    { comment = { file = "/repo/lua/init.lua", start_line = 42, end_line = 42, text = "c" }, snippet = {} },
    { comment = { file = "/elsewhere/x.lua", start_line = 1, end_line = 3, text = "d" }, snippet = {} },
  }, { cwd = "/repo" })
  T.ok(s:find("1. lua/init.lua:42\n", 1, true))
  T.ok(s:find("2. /elsewhere/x.lua:1-3\n", 1, true))
  T.ok(not s:find("code_context", 1, true), "no tags without snippet lines")
end)

T.test("prompt: format_ref is a bare citation ending in a space", function()
  local s = prompt.format_ref({ file = "/repo/lua/init.lua", start_line = 5, end_line = 10 }, { cwd = "/repo" })
  T.eq(s, "lua/init.lua:5-10 ")
end)

T.test("prompt: format_ref collapses a single line", function()
  T.eq(prompt.format_ref({ file = "/repo/a.rs", start_line = 7, end_line = 7 }, { cwd = "/repo" }), "a.rs:7 ")
end)

T.test("prompt: single-line sub-span renders path:line:colStart-colEnd", function()
  -- 0-indexed start col 4, exclusive end col 9 -> 1-indexed inclusive 5-9.
  T.eq(prompt.location({ file = "/repo/a.rs", start_line = 12, end_line = 12, cols = { 4, 9 } }, "/repo"),
    "a.rs:12:5-9")
end)

T.test("prompt: multi-line span keeps a line-only location", function()
  T.eq(prompt.location({ file = "/repo/a.rs", start_line = 12, end_line = 14, cols = { 4, 9 } }, "/repo"),
    "a.rs:12-14")
end)

T.test("prompt: _relpath shortens against the cwd, keeps outside paths absolute", function()
  T.eq(prompt._relpath("/repo/lua/init.lua", "/repo"), "lua/init.lua")
  T.eq(prompt._relpath("/repo/lua/init.lua", "/repo/"), "lua/init.lua", "trailing slash tolerated")
  T.eq(prompt._relpath("/elsewhere/x.lua", "/repo"), "/elsewhere/x.lua", "outside the cwd stays absolute")
  T.eq(prompt._relpath("/repo-other/x.lua", "/repo"), "/repo-other/x.lua", "prefix must end at a separator")
  T.eq(prompt._relpath("/repo/x.lua", ""), "/repo/x.lua", "no cwd known → unchanged")
end)
