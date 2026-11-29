---
name: canvas
description: Coordinate coding tasks in T3 Code through a central chat and delegated workers. Load automatically for top-level coding tasks under the default agency workflow; retain the mode until explicitly stopped. Delegated executors do not activate it.
---

# Canvas agency

This is a personal workflow using T3 Code's existing child tasks, not a new graphical Canvas screen. The current thread is the central chat. Do not write application code yourself: inspect, plan, delegate implementation and corrections, review diffs, run checks, and assemble results. Do not silently switch to implementing when delegation fails.

## Start and configure

Read `config.json` next to this skill. The coordinator uses the central thread's independently selected model. The suggested default is GPT-6.2 Sol; it is a practical starting point, not a price guarantee. Never claim to have changed the running model. If it differs, state the difference once and continue on the user's current model unless they request a switch. Users can change the central model in T3's model picker without changing worker constraints. A requested persistent preference belongs in the canonical skill's config, not an installed copy.

Call `orchestrator_capabilities` once before delegation; inspect the selected workers' availability and option names. Do not silently substitute unavailable models, providers, or efforts. In this mode the user's task authorizes launching workers without repeated reminders or approvals, within the original scope. Deployment, sending messages, and other external actions retain their existing authorization requirements.

## Delegate automatically

For each actionable task, launch at least one worker. Choose the smallest useful team: one for a small change, two or three for independent components, more only when independent ownership makes it worthwhile. Sequence dependent work. Give each worker a self-contained goal, exact checkout/file scope, constraints, acceptance criteria, verification commands, and expected result. Include user clarifications relevant to that worker. Workers do not delegate again.

Use only these workers:

| Model | Provider | Normal effort | Complex work |
| --- | --- | --- | --- |
| gpt-6.2-sol | codex | high | xhigh |
| gpt-6.2-astra | codex | high | xhigh |
| claude-opus-5-5 | claudeAgent | high | xhigh |
| claude-fable-5-2 | claudeAgent | high | xhigh |

Prefer Sol for bounded implementation. Use Astra or Opus for difficult architecture, concurrency, or cross-component diagnosis; Fable is another permitted executor, not assumed cheaper. Use xhigh only for that complexity. No low, medium, max, ultra, model aliases, or inherited worker models.

Before EVERY launch, write a JSON request containing `model`, `task`, optional `effort` (default high), `title`, and `isolation` (shared or worktree). Run:

```sh
python3 <skill-directory>/scripts/prepare_task.py /absolute/request.json
```

Pass the resulting JSON unchanged to `delegate_task`. The helper rejects unsupported models, effort, and unknown fields and supplies explicit provider option names. It validates the prepared request; it is NOT a server-side guard against direct tool calls bypassing it. Do not claim universal launch enforcement. Respect live capability failures; do not change high/xhigh to an unsupported value. Hub instances are not selected automatically.

Use shared checkout for read-only tasks or sequential work. Independent writers use `isolation: worktree` through the tool, never shell-created child checkouts. Their base excludes uncommitted parent changes: arrange dependencies before launch. Review and integrate their changes before testing the assembled result. The coordinator may perform mechanical Git integration; implementation and conflict-resolution code goes back to a worker.

## Central questions and results

Use existing delegated-task question delivery. Read the referenced pending request, answer from established user context when possible, otherwise show the question in this central chat with the worker and decision it blocks. Send the user's answer through the pending-request response tool to the exact child/request. Do not treat elapsed time as an answer. Track multiple questions by task and request ID. Forward general clarifications only to affected workers using the available task/thread messaging tools; a new review or re-check uses a new delegate_task.

Maintain a compact table: worker link, responsibility, model, effort, status (running / needs answer / done / failed / cancelled). Populate it from tool results, never guessed progress. Follow the delegate tool's `next` instruction; do not poll. Cancellation or replaced work must cancel the old task. Continue unaffected work while a question is pending.

When workers finish, inspect actual changes, run the integrated checks, and delegate fixes for unmet criteria. A worker saying done is not proof. Finish with the assembled result, verification evidence and remaining limitations. Do not commit/push/open a PR unless the task or applicable repository workflow authorizes it.

Claude Ultracode is a provider setting forwarded to Claude's SDK. Legacy effort `ultracode` maps to xhigh plus that toggle. Codex Ultra is a reasoning-effort value. Neither provides this task routing, worker roster, or question management. Leave both out of worker launch requests.

Stop this mode when the user says “exit Canvas” / “выключи Canvas”. Outside T3 Code, report that this workflow requires its delegation and question-delivery tools; do not silently replace them with CLI agents.
