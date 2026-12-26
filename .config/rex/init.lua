-- Rex configuration, the same on every Mac (dotfiles, main).
--
-- Key bindings go here, with rex.bind, not in Rex's Settings: the app keeps
-- shortcuts recorded there per machine, and they win over this file.
-- Appearance (theme, font, tabs, option key) can't be set from here;
-- dotfiles-setup writes it to the app's defaults (see the rex step there).
--
-- After an edit: rex config reload. To check: rex config check, rex keymap.
-- Docs: https://www.superlogical.com/rex/docs/customize/config.md

-- Show or hide Rex from anywhere.
rex.bind("alt+z", "client.visibility.toggle")

-- Rename and copy IDs.
rex.bind("shift+cmd+s", "session.rename")   -- was: switch the tab style
rex.bind("shift+cmd+r", "client.tab.rename")
rex.bind("alt+cmd+i", "pane.copy_id")

-- Taken away from Rex's defaults. `rex keymap` without a client warns that
-- it is not bound: it only knows this file's layer, not the app's defaults.
rex.unbind("shift+cmd+n", "client.window.new")

-- WhatsApp (wa, in ~/Development/whatsapp). alt+w goes to the running wa, or opens it in a
-- floating pane. Pressed in that floating pane it hides it; wa keeps running underneath.
rex.action{
  name  = "whatsapp",
  title = "WhatsApp",
  run   = function(ctx)
    -- Where wa runs in this session, or nil.
    local function find(session)
      local view = rex.session.view{ session_id = session }
      for _, w in ipairs(view and view.windows or {}) do
        for _, l in ipairs(w.layers) do
          for _, b in ipairs(l.blocks) do
            local p = b.creator_name == "com.superlogical.terminal"
              and rex.call("block.method", { session_id = session, block_id = b.block_id, method = "process" })
            if p and p.foreground and p.foreground.name == "wa" then
              local seen = w.window_id == view.active_window_id and w.focused_block_id == b.block_id
              return { block = b.block_id, window = w.window_id, layer = l, seen = seen }
            end
          end
        end
      end
    end

    local function check(_, err)
      if err ~= nil then error(err, 0) end
    end

    local here = find(ctx.session_id)
    if here and here.seen then
      if here.layer.kind ~= "tiled" then
        check(rex.session.set_layer_state{ layer_id = here.layer.layer_id, state = "minimized" })
      end
      return
    elseif here then
      check(rex.session.set_layer_state{ layer_id = here.layer.layer_id, state = "normal", focus = true })
      check(rex.session.focus_block{ block_id = here.block })
      return
    end

    for _, s in ipairs(rex.call("session.list").sessions) do
      local there = s.session_id ~= ctx.session_id and find(s.session_id)
      if there then
        check(rex.session.set_layer_state{
          session_id = s.session_id, layer_id = there.layer.layer_id, state = "normal", focus = true,
        })
        check(rex.session.focus_block{ session_id = s.session_id, block_id = there.block })
        rex.client.queue("session.select", { session_id = s.session_id, window_id = there.window })
        return
      end
    end

    check(rex.session.new_layer{
      bounds = { 0.15, 0.1, 0.7, 0.8 },
      focus  = true,
      layout = rex.layout.block{
        flavor  = "com.superlogical.terminal.shell",
        label   = "WhatsApp",
        options = { command = { "wa" } },
      },
    })
  end,
}
rex.bind("alt+w", "whatsapp")

-- After a restart, wa comes back in the chat it was showing.
rex.set("resume.trust.wa", { command = { "wa" } })
rex.set("resume.trust.wa_chat", { command = { "wa", "--chat", rex.match.name } })
