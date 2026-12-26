#!/usr/bin/env python3
"""Independently verify a real 10-page Khmer document's content and order."""
from pathlib import Path
import re
import sys

from pypdf import PdfReader

path = Path(sys.argv[1] if len(sys.argv) > 1 else "build/khmer-pagination-preview.pdf")
pdf = PdfReader(path)
assert len(pdf.pages) == 10, f"Unexpected page count {len(pdf.pages)}"
rows = []
for i, page in enumerate(pdf.pages, 1):
    text = page.extract_text()
    assert f"HEADER {i}" in text and f"FOOTER {i}" in text
    matches = re.findall(r"ROW\d{3} កម្ពុជា គ្រែ សួស្តី", text)
    assert len(matches) == (1 if i == 1 else 7 if i == 10 else 9)
    rows.extend(matches)
    assert ("BEFORE" in text) == (i == 1)
    assert ("AFTER" in text) == (i == 10)
assert rows == [f"ROW{i:03} កម្ពុជា គ្រែ សួស្តី" for i in range(1, 81)]
print("10 pages: all 80 Khmer lines exact, once each, ordered; header and footer preserved.")
