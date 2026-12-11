"""Prepare an explicit, validated T3 delegate_task payload; does not launch it."""
import json
import sys

MODELS = {
    "gpt-6.3-astra": ("codex", "reasoningEffort"),
    "gpt-6.2-sol": ("codex", "reasoningEffort"),
    "claude-opus-5-5": ("claudeAgent", "effort"),
    "claude-fable-5-2": ("claudeAgent", "effort"),
}


def prepare(request):
    if not isinstance(request, dict):
        raise ValueError("Request must be an object")
    if set(request) - {"model", "task", "effort", "title", "isolation"}:
        raise ValueError("Unknown request fields")
    model = request.get("model")
    if not isinstance(model, str) or model not in MODELS:
        raise ValueError("Worker model is not allowed")
    effort = request.get("effort", "high")
    if effort not in ("high", "xhigh"):
        raise ValueError("Worker effort must be high or xhigh")
    task = request.get("task")
    if not isinstance(task, str) or not task.strip():
        raise ValueError("A nonempty task is required")
    isolation = request.get("isolation", "shared")
    if isolation not in ("shared", "worktree"):
        raise ValueError("Invalid isolation")
    provider, option = MODELS[model]
    result = {
        "task": task,
        "mode": "async",
        "isolation": isolation,
        "target": {"providerInstanceId": provider, "model": model,
                   "options": {option: effort}},
    }
    if "title" in request:
        if not isinstance(request["title"], str) or not request["title"].strip():
            raise ValueError("Title must be nonempty text")
        result["title"] = request["title"]
    return result


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2:
            raise ValueError("Usage: prepare_task.py request.json")
        with open(sys.argv[1], encoding="utf-8") as source:
            print(json.dumps(prepare(json.load(source)), ensure_ascii=False))
    except (ValueError, OSError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(2)
