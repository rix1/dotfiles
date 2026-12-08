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
