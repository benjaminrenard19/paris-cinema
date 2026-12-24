---
name: clean-up
description: Removes build caches, temporary files, test screenshots and videos that are no longer needed for Sloth Cinema, and shows how much space it frees. Use when the user asks to clean up, free disk space or delete caches, screenshots or recordings, and at the end of a task that built the app, ran the simulator or took screenshots.
---

# Clean up

`clean.py` sorts what it finds into two groups:

- **Safe**: can be rebuilt, unused for a while, not open in any program. Deleted by `--apply`.
- **Ask**: screenshots, videos, app archives, old temporary folders of other sessions. Only listed. The user chooses.

## Steps

1. Finish first: the work is committed or handed over, and the test server and other programs you started are stopped.
2. Preview (deletes nothing):

   ```bash
   python3 .claude/skills/clean-up/clean.py
   ```

3. Delete the safe group:

   ```bash
   python3 .claude/skills/clean-up/clean.py --apply
   ```

4. Delete what you made yourself in this session (screenshots, recordings, app copies in your own scratchpad), by exact path. For a git worktree of yours, use `git worktree remove` without `--force`, once its commits are in `origin/main`. Remove your test apps from the simulator; run `scripts/clean_test_accounts.py` before removing one that signed in to the real Firebase.
5. If the ask group isn't empty, show the user each item with its size and what it is, and ask which ones to remove. Say which may still be needed: drawings waiting for their answer (check the memory notes on them), anything from today. Then move only those to the Trash:

   ```bash
   python3 .claude/skills/clean-up/clean.py --trash "path" "path"
   ```

6. Report the space freed, what was left and why. Space from trashed items comes back only when the user empties the Trash: never empty it yourself.

At the end of a task (the user didn't ask for a clean-up), do steps 1 to 4 and mention the ask group in one line.

## Never

- Delete anything the script reports as in use or recent, or force it by changing the ages, unless the user asks for that item.
- Delete files tracked by git, `data/`, `SDK/`, `.omdb-key`, `.tmdb-key`, or anything in the simulator belonging to the user's own app. The ignored files in `data/` are needed by the nightly scripts.
- Delete another session's temporary folder without the user's yes: it may hold unfinished work.
- Delete a simulator. Tell the user its size instead.
