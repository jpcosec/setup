---
name: agent-coordinator
description: Coordinate other agent sessions as workers through herdr. Use when the task requires dispatching work to other agents (pi, codex, claude, opencode, gemini) running in herdr panes, collecting their output, and orchestrating multi-agent turn-taking. The coordinator stays interactive; workers execute.
---

# Agent Coordinator (via herdr)

You are the coordinator. Other agents run inside herdr panes as workers. You
never do work you can delegate; you define tasks, dispatch, verify, iterate.

## Discover workers

```bash
bash ~/setup/herdr/coordination.sh agents
```

Returns `name status pane cwd`. Use the **pane id** (e.g. `w6:p6`) as TARGET
when several workers share a kind. A worker is only dispatchable when its
status is `idle`. `blocked` means it is waiting for input: read its pane and
answer.

## Dispatch a task (send + wait for completion + capture output)

```bash
bash ~/setup/herdr/coordination.sh dispatch w6:p6 "Run the test suite in $(pwd) and report failures only"
```

- Blocks until the worker is `idle` again (timeout: $HERDR_TIMEOUT_MS, default 10 min).
- Appends PROMPT + OUTPUT tail to `$HERDR_TRANSCRIPT` (default `./.herdr-coordination.md`).
- The printed output is the pane tail; use `read` for more context.

Rules:
- One task per dispatch. State the working directory, the goal, and what to report back.
- Workers do not see this conversation. Include all needed context in the prompt.
- Never dispatch to a `working` or `blocked` worker; wait or unblock first.
- Verify: after a code change dispatch, require the worker to run tests and
  report results; do not trust "done" without output.
- Iterate: if output is insufficient, dispatch a follow-up to the same TARGET.
- Terminate: when the goal is met, summarize the transcript; do not leave
  workers mid-task. Stop after dispatching; your turn resumes when idle.

## Fire-and-forget / inspection

```bash
bash ~/setup/herdr/coordination.sh say w6:p6 "message"   # no wait
bash ~/setup/herdr/coordination.sh wait w6:p6 idle       # block manually
bash ~/setup/herdr/coordination.sh read w6:p6            # pane output tail
```

## Start a new worker

```bash
bash ~/setup/herdr/coordination.sh spawn pi /path/to/repo
```

Starts the agent kind in that cwd, **in a separate `subagents` tab** — never in the
coordinator's pane, so worker output does not flood your screen. The tab is created
on the first spawn, reused (split) afterwards, and never steals focus. Kinds:
pi, claude, codex, opencode, gemini, cursor, amp, kilo, ... (`herdr agent start --help`).
Extra args after `[cwd]` are passed to the agent executable.

Agent names are auto-numbered (`pi`, `pi2`, `pi3`, ...) so spawning several workers
of the same kind does not collide.

### Which model a worker should run

Workers are cheap labour: they execute a scoped task, not architecture. Default to
**`pi` + DeepSeek Flash via the direct `deepseek` provider**, and never burn Opus on a subagent.

Prices below are per 1M tokens, read from the live OpenRouter and DeepSeek model
APIs (not guessed). All listed models were verified to actually execute tools.

| Use | Command tail |
|---|---|
| **Default worker** | `spawn pi <cwd> --provider deepseek --model deepseek-flash` (direct DeepSeek API; the owner's choice) |
| OpenRouter alternative | `spawn pi <cwd> --provider openrouter --model '~deepseek/deepseek-v4-flash-latest'` |
| **Second choice** | `spawn pi <cwd> --provider openrouter --model '~z-ai/glm-flash-latest'` |
| **Testing the harness** | `spawn pi <cwd> --provider openrouter --model nvidia/nemotron-3.5-lightning:free` |

Quote the `~` ids — bash globs them otherwise.

Caveat: OpenRouter entries in `~/.pi/agent/models.json` carry no metadata, so pi
shows the default **128k** window in its status line even though the model serves
1.31M. Fine for scoped worker tasks; if a worker must hold a huge context, use the
direct `deepseek` provider (declared as 1M locally) or add `contextWindow` to the
entry in `models.json`.

**DeepSeek Flash.** The direct provider is *not* the cheapest route:

| id | ctx | in | out | cache read |
|---|---|---|---|---|
| `deepseek/deepseek-flash` (direct API) | 1.0M | $0.15 | $0.60 | $0.003 |
| `openrouter/~deepseek/deepseek-v4-flash-latest` | **1.31M** | **$0.04** | **$0.10** | $0.01 |

OpenRouter is ~4x cheaper on input and 6x on output, with a bigger window. The
direct API only wins on cache reads ($0.003 vs $0.01), so it is the better pick
for the scout → fork pattern, where nearly every token is a cache hit. For
one-shot workers that read fresh files, use the OpenRouter route.

DeepSeek's *direct* API doubles its price at peak: 22:00–01:00 and 03:00–07:00
Chile time (all weekend is off-peak). OpenRouter pricing is flat.

**GLM Flash.**

| id | ctx | in | out | cache read |
|---|---|---|---|---|
| `z-ai/glm-5.3-flash` | 1.31M | $0.10 | $0.33 | $0.02 |
| `~z-ai/glm-flash-latest` | 1.31M | **$0.075** | **$0.25** | $0.015 |

The `-latest` alias is the same family, cheaper. Full `z-ai/glm-5.3` is $1.40/$4.40
— 14x the Flash input price, not worth it for a worker.

**Free models** are for testing the *plumbing* (does dispatch land, does the pane
report idle) — not for real work. Verified working with tools:
`nvidia/nemotron-3.5-lightning:free` (1M ctx), `nvidia/nemotron-3-ultra-550b-a55b:free`
(1M), `nex-agi/nex-n2.5-pro:free` (262k).

Two traps:
- The `openrouter/free` auto-router is **not** usable: it resolves to
  `thinkingmachines/*`, which return `403 ... only available on agentic harnesses`.
  Always name an explicit `:free` id.
- `z-ai/glm-5.2:free` does **not** support tools — useless as a worker.

### Managing the workers tab

```bash
bash ~/setup/herdr/coordination.sh workers-tab     # print tab id
bash ~/setup/herdr/coordination.sh workers-focus   # look at the workers
bash ~/setup/herdr/coordination.sh workers-close   # close tab + all workers
```

Finishing one worker. `close` accepts a name now, same as every other command:

```bash
bash ~/setup/herdr/coordination.sh ls               # my workers: pane status name cwd
bash ~/setup/herdr/coordination.sh ls --all         # every coordinator's workers
bash ~/setup/herdr/coordination.sh which pi2        # pane id a target resolves to
bash ~/setup/herdr/coordination.sh close pi2        # close ONE worker (name or pane id)
bash ~/setup/herdr/coordination.sh reap             # close my dead workers, forget stale panes
bash ~/setup/herdr/coordination.sh reap --finished  # also close my done/idle workers
bash ~/setup/herdr/coordination.sh help             # full command list
```

`ls`, `reap` and `help` are aliases. When in doubt about how to close something:
`which <name>` resolves it and `close <name>` closes it.

Rename the tab with `HERDR_WORKERS_TAB=<label>` (default `subagents`).
You still reach any worker by pane id or agent name from your own tab:
`dispatch pi2 "..."`, `read wJ:p5`.

## Start a worker forked from a pi session (inherited context)

```bash
bash ~/setup/herdr/coordination.sh spawn-fork pi <uuid> [/path/to/repo]
bash ~/setup/herdr/coordination.sh dispatch wN "<task>"
```

- `<uuid>`: full or partial pi session id (resolves local project dir first, then
  global), a session file path, or a `PI_SESSIONS_DIR` entry. pi only; other kinds
  are rejected.
- The worker starts with the source session's whole context (explored codebase,
  prior findings) and executes its new task from a fresh turn. Source session is
  never modified.
- Usage pattern: one scout worker explores the repo (read-only dispatch), then
  fork that session per subagent. Dispatch follow-up tasks promptly — provider
  prompt-cache TTL is ~5 min, so the inherited prefix stays cheap.
- Workers that write code should each run in their own worktree
  (`herdr worktree create`) to avoid edit collisions.

## Remote machines: robocop2, the executors' server

`coordination.sh agents` only lists the herdr agents on this machine. robocop2 is a separate server, reached
over Tailscale SSH. It is a saved herdr machine (`herdr machine list`); its own terminal calls itself `server`.
Its herdr has its own agents, and one of them is the **coordinator session**: it launches executors for the
desks through scion or Paseo (Paseo web UI: http://server:6767 from the tailnet). Learned 2026-11-30.

```bash
ssh robocop2 'export PATH=$HOME/.local/bin:$PATH; herdr agent list'   # find the coordinator's pane (ids change)
scp msg.txt robocop2:/tmp/msg.txt
ssh robocop2 'export PATH=$HOME/.local/bin:$PATH; herdr agent prompt <pane> "$(cat /tmp/msg.txt)" --wait --until idle --until done --until blocked; herdr agent read <pane> | tail -80'
```

- Look the pane up every time: pane ids (`wB:p4`) are not stable. Pick the coordinator by its terminal title,
  for example a title about scion, Paseo or the lab. Do not pick an executor that is working.
- It does not see this conversation. Write a self-contained message: the repo, the branch, the task ids and
  the question. Send long text through a file, as above, so the shell does not mangle it.
- Ask before you dispatch. Launching executors needs JP's OK: they use JP's Claude account, and runs have hit
  `limits_exceeded`. Keep it to one or two executors per repo at a time.
- How a desk dispatches: from the repo's desk, `deskops dispatch start executor|tester --task <id> --root .`
  launches the agent in scion or Paseo, depending on the desk config.
  - The desk needs `dispatch` in `desk/config.local.json` (runtime, workspace on the server, the roles). It
    also needs an `integrate` block in `desk/config.json` (remote, branch, `mode: pr`, suite). A desk without
    them cannot dispatch.
  - Each executor works in `.worktrees/<agent>` on `deskops/<agent>`. `deskops dispatch reap` brings its work
    back as a PR against `integrate.branch`.
  - Only a full deskops task is dispatchable: goal, scope, an executable validation, and its atoms and pills.
  - Repo clones on the server live under `/srv/repos/<repo>` (-> `/mnt/ssd/repos/<repo>`).

## Batch executors without panes: `pi -p` + `--fork` (cheapest for many tasks)

When a board has many scoped tasks (10+), run executors as background `pi -p`
processes instead of panes, **always forked from one base session**. Learned 2026-11-13
in MEPU (UI-8): 95 executor sessions started from zero, averaged 63 turns (up to 175),
and 99% of their tokens were the growing context re-read every turn.

1. **Base session once:** `pi -p --provider deepseek --model deepseek-flash --session-dir <dir> "<read the shared
   rules, the design doc, the code map, how to run tests/build; end with a short summary>"`. Keep its session path.
2. **One fork per task:** `pi -p --fork <base-session> --provider deepseek --model deepseek-flash "<task id, exact
   files to touch, exact commands, where to write the delivery file>"`. Launch forks close together (cache TTL ~5 min).
3. **Closed briefs:** list the files and commands; a brief that makes the executor explore costs more than the fork saves.
4. **Measure:** usage is in the session jsonl (`message.usage`: input, cacheRead, output). Compare before/after.
5. **Detect failure:** after launching, check each log within a minute; `pi -p` exits quietly on errors such as
   `402 Insufficient Balance`. Never report «running» without seeing the process and first output.
6. Keep scripts, logs and local test state out of `/tmp` (a reboot wipes them): use a persistent folder next to the repo.
7. If executors share one worktree they step on each other (lost commits on rebase, half builds). Prefer one branch
   per executor on top of the work branch, integrated by the coordinator.

**The review council is not an executor.** Council agents (agy, codex, … in their own herdr panes, own providers)
keep their context across reviews: dispatch reviews to their existing panes, never fork them, never clear their
context, never spawn new council agents when their panes exist. The fork pattern applies only to `pi` executors.

## Raw surface (when helpers are not enough)

`herdr agent prompt|wait|read|send-keys|list --json`, `herdr pane send-text`,
`herdr api snapshot`.
