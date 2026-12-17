# AI Engineering Team — Swarm Board

> **Single Source of Truth.** Every agent reads this board at the start of its run and updates it before finishing.
> Protocol: `.github/copilot-instructions.md` · Roles: `.ai-team/README.md` · Memory: `.ai-team/memory/<agent>.md`

---

## 1. Goal
- **Objective:** *(written by `@lead` from the user's request)*
- **Status:** `Planning` | `Building` | `Reviewing` | `Fixing` | `Done` | `Blocked`
- **Phase / Round:** *(e.g. Phase 3, fix round 1 of 2)*

---

## 2. File Ownership
> Set by `@architect`. During parallel phases an agent may **only edit paths it owns**. Need a change elsewhere? Post a message (Section 6).

| Owner | Paths |
|---|---|
| `@dev` | *(e.g. `src/server/**`, `src/db/**`)* |
| `@ux-ui` | *(e.g. `src/web/**`)* |
| `@qa` | *(e.g. `tests/**`)* |
| `@architect`, `@security`, `@lead` | `.ai-team/**` only |

---

## 3. Tasks
> Format: `- [ ] [Area] description — path/to/file` · tick `[x]` when done and append ` (done by @agent)`

### [Database] → `@dev`
- [ ] *(none yet)*

### [Backend] → `@dev`
- [ ] *(none yet)*

### [Frontend] → `@ux-ui`
- [ ] *(none yet)*

### [Tests] → `@qa`
- [ ] *(none yet)*

---

## 4. API Contracts
> Written by `@architect`, updated by `@dev`. `@ux-ui` builds against this, never guesses endpoints.

- *(none yet)*

---

## 5. Review Results

### Security Findings (by `@security`)
> `- [ ] [Critical|High|Medium|Low] file:line — issue — fix → @owner`

- *(none yet)*

### QA Failures (by `@qa`)
> `- [ ] test name — error — suspected root cause — file → @owner`

- *(none yet)*

---

## 6. Message Board
> Agents talk to each other here. Append only, newest at the bottom.
> Format: `- [ ] @from → @to: message` · the recipient ticks `[x]` and replies on a new line when handled.
> `@lead` delivers open messages to the recipient on its next run.

- *(none yet)*

---

## 7. Run Log (by `@lead`)
> One line per phase: what ran, in parallel or not, result.

- *(none yet)*
