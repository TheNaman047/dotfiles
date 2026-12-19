-- Rex config migrated from tmux, Herdr, Ghostty and kitty.

-- cmd+k clears the terminal; the session picker is on ctrl+s>s (tmux style).
rex.bind("cmd+k", "com.superlogical.terminal.clear")

-- Drop Rex's cmd-based split/focus/zoom defaults (clash with AeroSpace); use the ctrl+s prefix bindings.
for _, key in ipairs({
  "cmd+d", "shift+cmd+d", "shift+cmd+right", "shift+cmd+down", "shift+cmd+left", "shift+cmd+up", "cmd+enter",
  "alt+cmd+left", "alt+cmd+right", "alt+cmd+up", "alt+cmd+down",
  "shift+cmd+enter",
}) do
  rex.unbind(key)
end

-- vim-tmux-navigator style pane focus, no prefix. When (n)vim is in front the key
-- goes to it instead; nvim/lua/config/mux_nav.lua runs `rex focus` at a split edge.
local function is_vim(fg)
  if type(fg) ~= "table" then return false end
  for _, p in ipairs({ fg.name, fg.argv0, fg.path, fg.invoked_path }) do
    local base = type(p) == "string" and p:match("([^/]+)$") or ""
    -- Same family vim-tmux-navigator matches: vim, nvim, view, vimdiff, gvim, vimx...
    if base:match("^g?view$") or base:match("^g?n?vim?x?$") or base:match("^g?n?vim?x?diff$") then
      return true
    end
  end
  return false
end

-- Key-bound functions aren't documented to get ctx.block_id; fall back to the active window's focus.
local function focused_block(ctx)
  if ctx.block_id then return ctx.block_id end
  local view = rex.session.view{ session_id = ctx.session_id }
  if not view then return nil end
  for _, w in ipairs(view.windows or {}) do
    if w.window_id == view.active_window_id then return w.focused_block_id end
  end
end

for key, direction in pairs({ ["ctrl+h"] = "left", ["ctrl+j"] = "down", ["ctrl+k"] = "up", ["ctrl+l"] = "right" }) do
  rex.bind(key, function(ctx)
    local block = focused_block(ctx)
    local proc = block and rex.block.call("com.superlogical.terminal", "process", { block_id = block })
    if proc and is_vim(proc.foreground) then
      return false
    end
    rex.session.focus_direction{ session_id = ctx.session_id, direction = direction }
    return true
  end)
end

-- tmux (prefix ctrl+s)
rex.bind("ctrl+s>ctrl+s", "pane.send_key", { key = "ctrl+s" })
rex.bind("ctrl+s>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+s>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+s>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+s>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+s>shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+s>shift+l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("ctrl+s>shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+s>shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+s>ctrl+x", "pane.close")
rex.bind("ctrl+s>ctrl+f", "pane.zoom")
rex.bind("ctrl+s>shift+b", "pane.move_to_new_tab")
rex.bind("ctrl+s>o", "pane.split", { direction = "right" })
rex.bind("ctrl+s>i", "pane.split", { direction = "right" })
rex.bind("ctrl+s>\\", "pane.split", { direction = "right" })
rex.bind("ctrl+s>-", "pane.split", { direction = "down" })
rex.bind("ctrl+s>c", "client.tab.new")
rex.bind("ctrl+s>ctrl+r", "client.tab.rename")
rex.bind("ctrl+s>b", "session.new")

-- tmux repeatable bindings (bind -r): ctrl+s alt+r enters, enter/escape leaves
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+s>alt+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/h", "pane.focus", { direction = "left" })
rex.bind("repeat/j", "pane.focus", { direction = "down" })
rex.bind("repeat/k", "pane.focus", { direction = "up" })
rex.bind("repeat/l", "pane.focus", { direction = "right" })
rex.bind("repeat/shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/b", "session.new")

-- Herdr (prefix ctrl+s)
rex.bind("ctrl+s>r", "client.config.reload")
rex.bind("ctrl+s>,", "client.settings")
rex.bind("ctrl+s>v", "pane.split", { direction = "right" })
rex.bind("ctrl+s>shift+p", "pane.rename")
rex.bind("ctrl+s>tab", "pane.focus_next")
rex.bind("ctrl+s>shift+tab", "pane.focus_previous")
rex.bind("ctrl+s>ctrl+k", "client.tab.previous")
rex.bind("ctrl+s>ctrl+j", "client.tab.next")
rex.bind("ctrl+s>shift+x", "client.tab.close")
rex.bind("ctrl+s>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+s>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+s>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+s>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+s>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+s>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+s>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+s>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+s>9", "client.tab.goto", { index = 9 })
rex.bind("ctrl+s>s", "session.switch")
rex.bind("ctrl+s>t", "client.sidebar.toggle")
rex.bind("ctrl+s>shift+4", "session.rename") -- tmux's default prefix $
rex.bind("ctrl+s>shift+d", "session.close")
rex.bind("ctrl+s>ctrl+g", "session.switch")

-- Herdr resize mode: ctrl+s shift+r enters, enter/escape leaves
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("ctrl+s>shift+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Ghostty
rex.bind("alt+cmd+r", "client.config.reload")

-- Project workspaces, port of tmux/scripts/project-picker.sh (tmux prefix P).
-- ctrl+s p opens an fzf popup: jumps to the session if running, otherwise builds it first.
-- From a shell: rex do project name=vidopix   (prefix=test- select=false for a dry run)
local NVIM = "nvim .\n"
local CLAUDE_NVIM = [[nvim . -c "execute 'ClaudeCode agents --cwd ' . shellescape(getcwd())"]] .. "\n"

local function sh(script)
  local r = rex.exec{ "sh", "-c", script }
  return (r and r.ok and r.stdout) or ""
end

-- Each window: { name, dir relative to ~/Projects (or absolute), text typed into its shell }.
-- Panes start as a shell, so quitting nvim drops back to a prompt instead of closing it.
local PROJECTS = {
  { name = "vidopix", windows = function()
    return {
      { "backend", "ai-emotion/code/ai-emotion-backend", NVIM },
      { "infra", "ai-emotion/code/ai-emotion-infra", NVIM },
    }
  end },
  { name = "medlink", windows = function()
    -- Every alfa-medlink-* repo except git worktrees (-wt-), named after the part past the prefix.
    local w = {}
    for dir in sh('for d in ~/Projects/alfa/code/alfa-medlink-*/; do [ -d "$d" ] && echo "${d%/}"; done'):gmatch("[^\n]+") do
      if not dir:find("-wt-", 1, true) then
        w[#w + 1] = { dir:match("alfa%-medlink%-(.+)$"), dir, NVIM }
      end
    end
    return w
  end },
  { name = "coverstar", windows = function()
    return {
      { "backend", "coverstar/code/spotlight-backend", CLAUDE_NVIM },
      { "db-dev", "coverstar/code/spotlight-backend", "nvim -c 'DBUIConnect spotlight1-pgcat-dev'\n" },
      { "db-prod", "coverstar/code/spotlight-backend", "nvim -c 'DBUIConnect spotlight2-pgcat-prod'\n" },
      { "agents", "coverstar/code/coverstar-agents", NVIM },
    }
  end },
  { name = "alfa", windows = function()
    return { { "iac", "alfa/code/alfa-iac", NVIM } }
  end },
  { name = "emoney", windows = function()
    return { { "code", "emoney/code", NVIM } }
  end },
}

local function find_session(label)
  for _, s in ipairs(rex.call("session.list", {}).sessions or {}) do
    if s.label == label then return s.session_id end
  end
end

local function build_session(label, windows)
  local root = sh("cd ~/Projects && pwd"):gsub("\n$", "")
  local function window(w)
    local dir = w[2]:sub(1, 1) == "/" and w[2] or (root .. "/" .. w[2])
    return {
      window_label = w[1],
      layout = { block = { flavor = "com.superlogical.terminal.shell", options = { cwd = dir, initial_input = w[3] } } },
    }
  end
  local initial = {}
  for _, w in ipairs(windows) do initial[#initial + 1] = window(w) end
  local r = rex.call("session.create", { label = label, initial_windows = initial })
  -- Lua calls on any session but the caller's silently return nil until attached.
  pcall(rex.session.attach, { session_id = r.session_id })
  -- session.create leaves the last window active; tmux landed on the first.
  rex.call("session.focus_window", { session_id = r.session_id, window_id = r.initial_windows[1].window_id })
  return r.session_id
end

-- Show the session in every connected app (needs Remote Control on in Rex Settings > General).
local function show_session(session)
  for _, c in ipairs(rex.call("client.list", {}).clients or {}) do
    if c.info and c.info.kind == "app" and c.connection_state == "connected" then
      pcall(rex.call, "client.perform", { client_id = c.client_id, action = "session.select", args = { session_id = session } })
    end
  end
end

-- Rex.app answers rex.ui.pick with nil, "unsupported", so the picker is an fzf popup
-- (rex/scripts/project-picker.sh) that calls back into this action, like tmux's display-popup.
local function open_popup(session, script)
  rex.call("session.new_layer", {
    session_id = session,
    bounds = { 0.25, 0.25, 0.5, 0.45 },
    focus = true,
    layout = { block = { flavor = "com.superlogical.terminal.shell", options = {
      command = { "sh", "-c", "exec " .. script },
    } } },
  })
end

local function open_picker(session)
  open_popup(session, "~/.config/rex/scripts/project-picker.sh")
end

-- Dotfiles theme switcher (tmux prefix C-t). Rex's own theme picker only changes Rex;
-- this one runs set-theme.sh, which also re-themes Rex, nvim, Claude Code, tmux, Ghostty.
rex.action{
  name = "theme",
  title = "Switch Dotfiles Theme…",
  run = function(ctx)
    open_popup(ctx.session_id, "~/.config/theme/theme-picker.sh")
  end,
}
rex.bind("ctrl+s>ctrl+t", "theme")

rex.action{
  name = "project",
  title = "Open Project Workspace…",
  run = function(ctx, args)
    args = args or {}
    if args.list then
      local out = {}
      for _, p in ipairs(PROJECTS) do
        out[#out + 1] = { name = p.name, running = find_session(p.name) ~= nil }
      end
      return out
    end
    local name = args.name
    if not name then return open_picker(ctx.session_id) end
    local project
    for _, p in ipairs(PROJECTS) do
      if p.name == name then project = p end
    end
    if not project then error("project: unknown project '" .. tostring(name) .. "'") end

    local label = (args.prefix or "") .. name
    local session = find_session(label)
    if not session then
      local windows = project.windows()
      if #windows == 0 then error("project: no directories found for '" .. name .. "'") end
      session = build_session(label, windows)
    end
    if args.select ~= "false" then show_session(session) end
    return { session_id = session, label = label }
  end,
}
rex.bind("ctrl+s>p", "project")
