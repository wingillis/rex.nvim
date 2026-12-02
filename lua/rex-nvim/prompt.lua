local M = {}

-- Default closing line of a formatted batch. setup() exposes this as the
-- `closing_instruction` option; keeping the constant here also lets
-- prompt.format be used on its own without going through init.
M.DEFAULT_CLOSING_INSTRUCTION = "Please address each comment."

-- Only the first few lines of a selection are useful as context. A long block
-- buries its own comment (and the next one) under quoted code, so it is cut
-- short and the cut is called out instead of being silent.
local MAX_SNIPPET_LINES = 3

function M.format(items, opts)
  opts = opts or {}
  local lines = { "Code review comments from my editor:", "" }
  for i, item in ipairs(items) do
    local c = item.comment
    table.insert(lines, string.format("%d. %s", i, M.location(c, opts.cwd)))
    local snippet = item.snippet or {}
    if #snippet > 0 then
      -- The tags mark quoted text as code context rather than instructions,
      -- so an agent does not read a selected line as something to do.
      table.insert(lines, "   <code_context>")
      for j = 1, math.min(MAX_SNIPPET_LINES, #snippet) do
        table.insert(lines, "   > " .. snippet[j])
      end
      local omitted = #snippet - MAX_SNIPPET_LINES
      if omitted > 0 then
        table.insert(lines, string.format("   … %d more %s omitted", omitted,
          omitted == 1 and "line" or "lines"))
      end
      table.insert(lines, "   </code_context>")
    end
    -- Continuation lines are indented too, so a multi-line comment stays one item.
    table.insert(lines, "   Comment: " .. c.text:gsub("\n", "\n   "))
    table.insert(lines, "")
  end
  local closing = opts.closing_instruction
  if closing == nil then closing = M.DEFAULT_CLOSING_INSTRUCTION end
  -- An empty string means "no closing line at all" rather than "use default".
  if closing ~= "" then table.insert(lines, closing) end
  return table.concat(lines, "\n")
end

-- `file` shortened against the agent's cwd, so a reference reads as a path you
-- would type ("lua/rex-nvim/init.lua"), not a wall of home directory. A file
-- outside the agent's cwd keeps its absolute path -- it is the only spelling
-- that still resolves from there.
function M._relpath(file, cwd)
  if not cwd or cwd == "" then
    return file
  end
  local prefix = cwd:gsub("/$", "") .. "/"
  if file:sub(1, #prefix) == prefix then
    return file:sub(#prefix + 1)
  end
  return file
end

-- The one spelling of a location, shared by comments and references: the path
-- shortened against `cwd`, and a single line collapsed to `path:12`.
function M.location(item, cwd)
  local path = M._relpath(item.file, cwd)
  if item.start_line == item.end_line then
    if item.cols then
      -- Single-line sub-span: 1-indexed inclusive byte columns (path:12:5-20).
      return string.format("%s:%d:%d-%d", path, item.start_line, item.cols[1] + 1, item.cols[2])
    end
    return string.format("%s:%d", path, item.start_line)
  end
  return string.format("%s:%d-%d", path, item.start_line, item.end_line)
end

-- A bare file:line citation for dropping into a half-typed message: no header,
-- no code, no comment text. Ends with a space so the sentence carries on where
-- the reference stops.
function M.format_ref(item, opts)
  opts = opts or {}
  return M.location(item, opts.cwd) .. " "
end

return M
