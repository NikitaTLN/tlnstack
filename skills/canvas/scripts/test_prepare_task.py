import unittest
from prepare_task import MODELS, prepare

EXPECTED_MODELS = {
    "gpt-6.2-sol": ("codex", "reasoningEffort"),
    "gpt-6.3-astra": ("codex", "reasoningEffort"),
    "claude-opus-5-5": ("claudeAgent", "effort"),
    "claude-fable-5-2": ("claudeAgent", "effort"),
}


class PrepareTests(unittest.TestCase):
    def test_allowed_workers_and_efforts(self):
        self.assertEqual(MODELS, EXPECTED_MODELS)
        for model, (provider, option) in EXPECTED_MODELS.items():
            for effort in ("high", "xhigh"):
                result = prepare(dict(model=model, effort=effort, task="Inspect"))
                self.assertEqual(result["target"], dict(providerInstanceId=provider,
                                 model=model, options={option: effort}))

    def test_defaults(self):
        result = prepare(dict(model="gpt-6.2-sol", task="Inspect"))
        self.assertEqual(result["target"]["options"], {"reasoningEffort": "high"})
        self.assertEqual(result["isolation"], "shared")

    def test_rejects_bypass(self):
        for override in ({"model": "opus"}, {"model": []}, {"effort": "ultra"},
                         {"effort": "medium"}, {"effort": "max"},
                         {"target": {}}, {"task": " "}, {"isolation": "unknown"},
                         {"title": 5}, {"runtimeMode": "full-access"}):
            with self.subTest(override=override), self.assertRaises(ValueError):
                prepare(dict(model="gpt-6.2-sol", task="Inspect") | override)


if __name__ == "__main__":
    unittest.main()
