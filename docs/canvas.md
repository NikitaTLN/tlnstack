# Canvas agency

Agency mode is the default for every new top-level coding session through the
canonical global instructions. No skill invocation is required. In T3 Code,
choose the central chat's model and give it a task, for example:

> Включи Canvas. Реализуй <задача>. Сам код не пиши: запускай исполнителей,
> задавай их вопросы здесь и собери проверенный результат.

Follow-up tasks and clarifications stay in this mode. Say “выключи Canvas” to
return to ordinary work. The central thread uses your selected model; the
suggestion in `skills/canvas/config.json` is independently editable and does not
change a running thread automatically. Sol is the initial suggestion, without a
pricing guarantee.

The skill uses T3's existing delegated tasks, question delivery and completion
notifications. Worker tasks appear as child threads. The coordinator reports
responsibility, model, effort, and status. It chooses how many workers can
usefully run in parallel and delegates code fixes as well as initial work.

Workers are limited by the request-preparation helper to GPT-6.3 Astra, GPT-6.2
Sol, and Claude Opus 5.5/Fable 5.2, high by default or xhigh for difficult work. The helper
validates and emits tool arguments; the skill requires using those arguments.
This is not a server-side enforcement boundary: a direct delegate_task call can
bypass it. There is no new graphical Canvas screen, automatic central-model
switch, or filesystem sandbox preventing the coordinator from writing code.
Those constraints are instructions in this first working version.

Claude Ultracode is a separate SDK setting (legacy effort maps to xhigh plus
that setting); Codex Ultra is a reasoning effort. Neither replaces delegation.
Neither is enabled by this workflow. Availability is checked against T3's live
provider catalog, and unavailable selections must be reported, not substituted.
