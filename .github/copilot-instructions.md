# Multi-Agent Swarm Protocol

Applies to every agent in this workspace (`@lead`, `@architect`, `@dev`, `@ux-ui`, `@security`, `@qa`).

## Start of every run
1. Read `.ai-team/memory/<your-name>.md` (your notes from earlier runs).
2. Read `.ai-team/board.md`: Goal, File Ownership, your tasks, and **open messages addressed to you** in Section 6.
3. Read only the files your current tasks point to. Do not scan the whole repo (saves the daily request quota).

## While working
- **Stay in your lane:** edit only the paths you own in "File Ownership". Other agents may be running at the same time.
- **Need something from another agent?** Do not edit their files. Append to Section 6: `- [ ] @you → @them: what you need and why`, then continue with what you can do.
- **Handle your messages:** for each open message to you, act on it, tick it `[x]`, and add a one-line reply.
- **Never rely on chat history.** Everything the next agent needs must be on the board.

## End of every run
1. Tick finished tasks `[x]` and append ` (done by @you)`, with the file paths you changed.
2. Update API Contracts if you changed an endpoint or payload.
3. Add 1–3 short lines to `.ai-team/memory/<your-name>.md`: decisions, conventions, file locations, mistakes to avoid. Remove lines that are no longer true.
4. Finish with a 3-line summary: **Done** / **Open messages I posted** / **Blockers**.
