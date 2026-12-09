-- close_new_window.applescript  (MIT, project LICENSE)
--
-- Toggle-off safety net. When the toggle command closes the
-- preview and produces no output, TextMate might still create
-- an (empty) preview window for that output-less run. This
-- watcher is spawned detached at that moment and, for ~4
-- seconds, closes the first window that is neither the editor
-- nor in the known-ids snapshot taken after the close.
--
-- Usage:
--   osascript close_new_window.applescript <editor_id> <known_window_ids_csv> \
--     [genfile] [expected_gen]
--
-- Generation guard: every manual toggle increments the genfile.
-- If the generation has moved on since this closer was spawned,
-- a newer toggle has taken over (and may be reusing the very
-- window we would close) — abort without closing anything.
--
-- Log: ~/Library/Logs/MarkdownStickyPreview.log

on logmsg(msg)
	try
		set logpath to (system attribute "HOME") & "/Library/Logs/MarkdownStickyPreview.log"
		do shell script "echo " & quoted form of ((current date) as text) & " " & quoted form of msg & " >> " & quoted form of logpath
	end try
end logmsg

on run argv
	if (count of argv) < 2 then return
	set editor_id to (item 1 of argv) as integer
	set known_ids to {}
	if (item 2 of argv) is not "" then
		set AppleScript's text item delimiters to ","
		set parts to text items of (item 2 of argv)
		set AppleScript's text item delimiters to {}
		repeat with p in parts
			try
				set end of known_ids to (p as integer)
			end try
		end repeat
	end if

	set genfile to missing value
	set expected_gen to missing value
	if (count of argv) >= 4 then
		set genfile to item 3 of argv
		set expected_gen to (item 4 of argv)
	end if

	repeat 16 times
		tell application "TextMate"
			repeat with w in windows
				set wid to id of w
				if wid is not editor_id and wid is not in known_ids then
					if genfile is not missing value then
						try
							set cur_gen to do shell script "/bin/cat " & quoted form of genfile
						end try
						if cur_gen is not expected_gen then
							my logmsg("closer: generation moved on (" & expected_gen & " -> " & cur_gen & "), aborting without closing")
							return
						end if
					end if
					try
						my logmsg("closer: closing stray window " & wid & " (" & (name of w) & ")")
						close w
					on error errm
						my logmsg("closer: FAILED to close window " & wid & ": " & errm)
					end try
					return
				end if
			end repeat
		end tell
		delay 0.25
	end repeat
	my logmsg("closer: no stray window appeared, exiting")
end run
