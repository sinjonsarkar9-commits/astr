"""Builds Preview/ASTRA_KEY_Preview.html from preview_template.html.

The AI prompts are extracted from Shared/Services/PromptEngine.swift so the web preview sends
exactly the same instructions as the iOS app. Re-run after changing the Swift prompts:

    python Preview/build_preview.py
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SWIFT = ROOT / "Shared" / "Services" / "PromptEngine.swift"
TEMPLATE = Path(__file__).resolve().parent / "preview_template.html"
OUTPUT = Path(__file__).resolve().parent / "ASTRA_KEY_Preview.html"


def swift_multiline(source: str, start: int) -> tuple[str, int]:
    """Parses a Swift multi-line string literal whose opening \"\"\" ends at `start`."""
    end = source.index('"""', start)
    body = source[start:end]
    lines = body.split("\n")
    # First line is the rest of the opening-delimiter line (empty); last line is the
    # closing delimiter's indentation, which is stripped from every line.
    indent = lines[-1]
    out = []
    for line in lines[1:-1]:
        out.append(line[len(indent):] if line.startswith(indent) else line.lstrip())
    return "\n".join(out), end + 3


def named_literal(source: str, name: str, after: int = 0) -> tuple[str, int]:
    match = re.compile(r"let " + re.escape(name) + r' = """').search(source, after)
    if not match:
        sys.exit(f"Could not find literal '{name}' in PromptEngine.swift")
    return swift_multiline(source, match.end())


def main() -> None:
    source = SWIFT.read_text(encoding="utf-8")
    strict, _ = named_literal(source, "strictOutputRule")
    translation, _ = named_literal(source, "translationRules")

    prompts = {}
    for case, key in [
        ("tiktokSlang", "tiktok_slang"),
        ("grammarCorrect", "grammar_correct"),
        ("normalTranslate", "normal_translate"),
        ("hardTranslate", "hard_translate"),
    ]:
        case_pos = source.index(f"case .{case}:\n            let system")
        text, _ = named_literal(source, "system", case_pos)
        text = text.replace(r"\(strictOutputRule)", strict).replace(r"\(translationRules)", translation)
        if r"\(" in text:
            sys.exit(f"Unresolved interpolation in {case} prompt")
        prompts[key] = text

    max_tokens = int(re.search(r"defaultMaxOutputTokens = (\d+)", source).group(1))
    data = {"prompts": prompts, "maxOutputTokens": max_tokens}

    template = TEMPLATE.read_text(encoding="utf-8")
    html = template.replace("/*__PROMPT_DATA__*/null", json.dumps(data, ensure_ascii=False, indent=1))
    OUTPUT.write_text(html, encoding="utf-8")
    print(f"Wrote {OUTPUT} ({len(prompts)} prompts, maxOutputTokens={max_tokens})")


if __name__ == "__main__":
    main()
