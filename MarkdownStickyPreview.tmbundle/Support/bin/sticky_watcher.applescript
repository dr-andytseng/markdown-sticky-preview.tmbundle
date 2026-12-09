-- sticky_watcher.applescript  (MIT, project LICENSE)
--
-- Background watcher for Toggle Sticky Preview. Spawned detached
-- (own session) just before the preview renders. It:
--   1. polls for the preview window (first new window, or — after
--      a ~2s grace period — an existing preview window TextMate
--      reused),
--   2. places it to the right of the editor at equal size and
--      records editor|preview in the state file,
--   3. keeps them stuck together bidirectionally: every ~0.2s,
--      whichever window the user moved/resized carries the other
--      along (preview mirrors editor, and editor mirrors preview).
-- Exits when either window closes, after ~2 hours, or when a
-- fresh toggle supersedes it (pidfile kill, see toggle_preview.sh).
-- Talks to TextMate only (Automation permission); never to
-- System Events, so no Accessibility permission is involved.
--
-- Usage:
--   osascript sticky_watcher.applescript \
--     <editor_id> <x1> <y1> <x2> <y2> <known_window_ids_csv>
--
-- Log: ~/Library/Logs/MarkdownStickyPreview.log
-- State: ~/Library/Logs/MarkdownStickyPreview.state  ("editor|preview")

on logmsg(msg)
	try
		set logpath to (system attribute "HOME") & "/Library/Logs/MarkdownStickyPreview.log"
		do shell script "echo " & quoted form of ((current date) as text) & " " & quoted form of msg & " >> " & quoted form of logpath
	end try
end logmsg

on run argv
	if (count of argv) < 5 then
		my logmsg("watcher: bad arguments, exiting")
		return
	end if
	set editor_id to (item 1 of argv) as integer
	set x1 to (item 2 of argv) as integer
	set y1 to (item 3 of argv) as integer
	set x2 to (item 4 of argv) as integer
	set y2 to (item 5 of argv) as integer
	set gap to 0

	set known_ids to {}
	if (count of argv) >= 6 and (item 6 of argv) is not "" then
		set AppleScript's text item delimiters to ","
		set parts to text items of (item 6 of argv)
		set AppleScript's text item delimiters to {}
		repeat with p in parts
			try
				set end of known_ids to (p as integer)
			end try
		end repeat
	end if
	set started to (current date)
	my logmsg("watcher: watching (editor " & editor_id & ")")

	-- Phase 1: locate the preview window.
	-- Fast paths (checked every ~0.1s): a brand-new window id, or a
	-- known preview window transitioning hidden -> visible (TextMate
	-- re-showing its pooled preview window). The 2s grace fallback
	-- below only fires if neither happens quickly.
	set initial_visible to {}
	try
		tell application "TextMate"
			repeat with w in windows
				if (visible of w) is true and (name of w) contains "Preview" then
					set end of initial_visible to (id of w)
				end if
			end repeat
		end tell
	end try
	set preview_id to missing value
	repeat 200 times
		tell application "TextMate"
			repeat with w in windows
				set wid to id of w
				if wid is not editor_id and wid is not in known_ids then
					set preview_id to wid
					exit repeat
				end if
				if wid is not editor_id and wid is in known_ids and wid is not in initial_visible and (visible of w) is true and (name of w) contains "Preview" then
					set preview_id to wid
					exit repeat
				end if
			end repeat
		end tell
		if preview_id is not missing value then exit repeat
		delay 0.1
		if (current date) - started > 2 and preview_id is missing value then
			tell application "TextMate"
				repeat with w in windows
					set wid to id of w
					if wid is not editor_id and (visible of w) is true and (name of w) contains "Preview" then
						set preview_id to wid
						exit repeat
					end if
				end repeat
			end tell
		end if
	end repeat

	if preview_id is missing value then
		my logmsg("watcher: no preview window found within 20s, exiting")
		return
	end if

	-- Phase 2: place it right of the editor, equal size.
	-- Deliberately unclamped: Finder's "bounds of desktop" returns
	-- the desktop icon grid on this machine, not the screen size.
	set bx1 to x2 + gap
	set bx2 to bx1 + (x2 - x1)
	try
		tell application "TextMate"
			try
				set bounds of (first window whose id is editor_id) to {x1, y1, x2, y2}
			end try
			set bounds of (first window whose id is preview_id) to {bx1, y1, bx2, y2}
			set index of (first window whose id is editor_id) to 1
			activate
		end tell
		try
			set statepath to (system attribute "HOME") & "/Library/Logs/MarkdownStickyPreview.state"
			do shell script "printf '%s|%s' " & (editor_id as text) & " " & (preview_id as text) & " > " & quoted form of statepath
		end try
		my logmsg("watcher: placed preview " & preview_id & " at {" & bx1 & ", " & y1 & ", " & bx2 & ", " & y2 & "}; now sticky")
	on error errm
		my logmsg("watcher: FAILED to place preview " & preview_id & ": " & errm)
		return
	end try

	-- Phase 3: bidirectional sticky follow (~2h max, exits when
	-- either window closes). Whichever window the user moves or
	-- resizes, the other is carried to match: editor -> preview
	-- (preview right of editor, equal size), and preview -> editor
	-- (editor resized to the preview's size, positioned so the
	-- preview stays {editor_right + gap, editor_top}). Changes we
	-- make ourselves are recorded in last_*_bounds first, so our
	-- own moves never re-trigger the opposite direction (no loop).
	-- If both changed within one poll interval, editor wins.
	set last_editor_bounds to {x1, y1, x2, y2}
	set last_preview_bounds to {bx1, y1, bx2, y2}
	set last_carry_log to (current date)
	repeat 36000 times
		set editor_alive to false
		set preview_alive to false
		set cur_editor to missing value
		set cur_preview to missing value
		try
			tell application "TextMate"
				repeat with w in windows
					if (id of w) is editor_id then
						set editor_alive to true
						set cur_editor to bounds of w
					else if (id of w) is preview_id then
						set preview_alive to true
						set cur_preview to bounds of w
					end if
				end repeat
			end tell
		on error errm
			my logmsg("sticky: poll error (continuing): " & errm)
			set editor_alive to true
			set preview_alive to true
		end try
		if editor_alive is false or preview_alive is false then
			my logmsg("watcher: window closed (editor_alive=" & editor_alive & ", preview_alive=" & preview_alive & "), exiting")
			return
		end if
		set editor_changed to (cur_editor is not missing value and cur_editor is not last_editor_bounds)
		set preview_changed to (cur_preview is not missing value and cur_preview is not last_preview_bounds)
		if editor_changed then
			set cx1 to item 1 of cur_editor
			set cy1 to item 2 of cur_editor
			set cx2 to item 3 of cur_editor
			set cy2 to item 4 of cur_editor
			set px1 to cx2 + gap
			set px2 to px1 + (cx2 - cx1)
			try
				tell application "TextMate"
					set bounds of (first window whose id is preview_id) to {px1, cy1, px2, cy2}
				end tell
				if (current date) - last_carry_log > 2 then
					my logmsg("sticky: editor {" & cx1 & ", " & cy1 & ", " & cx2 & ", " & cy2 & "} -> preview {" & px1 & ", " & cy1 & ", " & px2 & ", " & cy2 & "}")
					set last_carry_log to (current date)
				end if
			on error errm
				my logmsg("sticky: FAILED to carry preview: " & errm)
			end try
			set last_editor_bounds to cur_editor
			set last_preview_bounds to {px1, cy1, px2, cy2}
		else if preview_changed then
			set px1 to item 1 of cur_preview
			set py1 to item 2 of cur_preview
			set px2 to item 3 of cur_preview
			set py2 to item 4 of cur_preview
			set ex2 to px1 - gap
			set ex1 to ex2 - (px2 - px1)
			try
				tell application "TextMate"
					set bounds of (first window whose id is editor_id) to {ex1, py1, ex2, py2}
				end tell
				if (current date) - last_carry_log > 2 then
					my logmsg("sticky: preview {" & px1 & ", " & py1 & ", " & px2 & ", " & py2 & "} -> editor {" & ex1 & ", " & py1 & ", " & ex2 & ", " & py2 & "}")
					set last_carry_log to (current date)
				end if
			on error errm
				my logmsg("sticky: FAILED to carry editor: " & errm)
			end try
			set last_preview_bounds to cur_preview
			set last_editor_bounds to {ex1, py1, ex2, py2}
		end if
		delay 0.2
	end repeat
	my logmsg("watcher: 2h sticky limit reached, exiting (toggle again to resume)")
end run
