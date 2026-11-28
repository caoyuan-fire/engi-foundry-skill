import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-docs" / "SKILL.md"


class DocsContractTests(unittest.TestCase):
    def test_docs_requires_explicit_detailed_document_request(self):
        content = SKILL.read_text()
        self.assertIn("only for an explicit request for a detailed document", content)
        self.assertIn("Use Router Runtime Rules for HANDOFF_NODE notes", content)

    def test_docs_uses_project_records_without_invention(self):
        content = SKILL.read_text()
        self.assertIn("primary records and artifacts", content)
        self.assertIn("Give the judgment, inference, or range the primary records support", content)
        self.assertIn("do not dump records, raw logs, prompts, or reasoning", content)

    def test_docs_uses_shared_writing_rules_and_fit_for_purpose_format(self):
        content = SKILL.read_text()
        self.assertIn("runtime", content.lower())
        self.assertIn("../engifoundry-router/SKILL.md#document-delivery", content)
        self.assertIn("Use a format that fits the user's request and the document's purpose", content)

    def test_docs_is_rules_without_program_interface(self):
        self.assertFalse((SKILL.parent / "scripts").exists())


if __name__ == "__main__":
    unittest.main()
