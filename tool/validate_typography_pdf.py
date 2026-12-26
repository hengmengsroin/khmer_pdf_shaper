#!/usr/bin/env python3
"""Independent semantic checks for the actual public-widget PDF preview."""
from pathlib import Path
import re
import sys

from pypdf import PdfReader

path = Path(sys.argv[1] if len(sys.argv) > 1 else "build/khmer-typography-preview.pdf")
pdf = PdfReader(path)
assert len(pdf.pages) == 1
text = pdf.pages[0].extract_text()
assert "HIDDEN_TEXT" not in text
assert "SKU-2026-" in text and "12345678901234567890" not in text
assert text.count("ស្វាគមន៍") == 2 and text.count("សូម អរគុណ") >= 1
assert len(re.findall(r"\.\.\.|…", text)) >= 2
print("Rendered PDF: both paragraph layouts, visible product/SKU prefixes, two ellipses; hidden text absent.")
