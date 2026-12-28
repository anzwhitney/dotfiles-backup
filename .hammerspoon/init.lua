require("hs.ipc") -- enables the `hs` command-line tool

local TERMINAL = "com.apple.Terminal"

-- Focus the nearest fullscreen (Split View) window in a direction ("west" or "east").
-- Returns true if there was a window to focus.
function focusDir(dir)
  local win = hs.window.focusedWindow()
  if not win or not win:isFullScreen() then return false end
  local from = win:frame().x
  local target, best
  for _, w in ipairs(hs.window.visibleWindows()) do
    -- isStandard skips Chrome's fullscreen toolbar strips, which are separate windows.
    if w:id() ~= win:id() and w:isStandard() and w:isFullScreen() then
      local x = w:frame().x
      local dist = dir == "west" and from - x or x - from
      if dist > 50 and (not best or dist < best) then
        target, best = w, dist
      end
    end
  end
  if not target then return false end
  target:focus()
  return true
end

-- Ctrl-h / Ctrl-l outside Terminal. Inside Terminal, tmux and vim handle these keys
-- and call focusDir through ~/.local/bin/focus-window-at-edge.
-- Returning false passes the key through to the app. Global so it isn't garbage collected.
local dirs = { [hs.keycodes.map.h] = "west", [hs.keycodes.map.l] = "east" }
navTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(e)
  local dir = dirs[e:getKeyCode()]
  if not dir or not e:getFlags():containExactly({ "ctrl" }) then return false end
  local app = hs.application.frontmostApplication()
  if not app or app:bundleID() == TERMINAL then return false end
  return focusDir(dir)
end)
navTap:start()
