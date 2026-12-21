import unittest

from backend.assistant import build_structured_response, strip_markdown


class AssistantFormattingTests(unittest.TestCase):
    def test_strip_markdown_removes_artifacts_preserves_financial_math(self) -> None:
        raw = (
            "### Executive Summary\n"
            "**NIFTY 50** closed at *₹25,570.00* (-0.62%).\n"
            "* Key metric: `2 * 3 = 6`\n"
            "```text\nSample block\n```\n"
            "**Risks & Limitations**\n"
            "- Data delayed 1–3 minutes."
        )
        cleaned = strip_markdown(raw)
        self.assertNotIn("**", cleaned)
        self.assertNotIn("###", cleaned)
        self.assertNotIn("```", cleaned)
        self.assertNotIn("`", cleaned)
        self.assertIn("₹25,570.00", cleaned)
        self.assertIn("-0.62%", cleaned)
        self.assertIn("2 * 3 = 6", cleaned)
        self.assertIn("• Key metric:", cleaned)

    def test_build_structured_response_sections(self) -> None:
        text = (
            "Executive Summary\n"
            "NIFTY 50 slipped 0.62% on broad selling.\n"
            "Key Findings\n"
            "• Breadth stood at 7 advances / 39 declines.\n"
            "• KOTAKBANK held flat at ₹520.80.\n"
            "Risks and Limitations\n"
            "• Delayed 1–3 min feed.\n"
        )
        out = build_structured_response(
            text,
            question="Summarize NIFTY 50",
            symbol="NIFTY 50",
            tools_used=["cm_get_index_quote"],
            model="gemini-2.5-flash",
        )
        self.assertEqual(out["title"], "NIFTY 50 Research Brief")
        self.assertIn("0.62%", out["executive_summary"])
        self.assertEqual(len(out["key_findings"]), 2)
        self.assertEqual(len(out["risks_and_limitations"]), 1)
        self.assertEqual(out["sources"], ["cm_get_index_quote"])


if __name__ == "__main__":
    unittest.main()
