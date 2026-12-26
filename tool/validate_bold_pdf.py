#!/usr/bin/env python3
"""Verify the actual mixed Regular/Bold preview PDF, independent of Dart."""
from io import BytesIO
from pathlib import Path
import sys

from fontTools.ttLib import TTFont
from pypdf import PdfReader

path = Path(sys.argv[1] if len(sys.argv) > 1 else "build/khmer-bold-preview.pdf")
reader = PdfReader(path)
assert len(reader.pages) == 2
expected = [
    "KHMER PDF SHAPER\nវិក្កយបត្រ Invoice 1042\nREGULAR 18 PT\n"
    "ភាសាខ្មែរ សួស្តី កម្ពុជា\nBOLD 18 PT\nភាសាខ្មែរ សួស្តី កម្ពុជា\n"
    "ឈ្មោះទំនិញ តម្លៃ USD\nផលិតផល ABC កម្ពុជា 12.3456\nសរុប Total 12.3456 USD",
    "គ្រែ ខ្ញុំ កម្ពុជា\nសួស្តី កម្ពុជា",
]
faces = {}
for i, page in enumerate(reader.pages):
    assert page.extract_text().strip() == expected[i], f"Page {i + 1} extraction mismatch"
    for ref in page["/Resources"]["/Font"].values():
        font = ref.get_object()
        name = str(font["/BaseFont"])
        if name not in ("/Battambang-Regular", "/Battambang-Bold"):
            continue
        assert font["/Subtype"] == "/Type0"
        assert "/ToUnicode" in font
        cid = font["/DescendantFonts"][0].get_object()
        assert "/CIDToGIDMap" in cid
        data = cid["/FontDescriptor"].get_object()["/FontFile2"].get_object().get_data()
        with TTFont(BytesIO(data)) as ttf:
            weight = ttf["OS/2"].usWeightClass
            assert weight == (700 if name.endswith("Bold") else 400)
            assert 1 < len(ttf.getGlyphOrder()) < 500  # not a full font
            faces[name] = weight
assert faces == {"/Battambang-Regular": 400, "/Battambang-Bold": 700}
print("Both embedded font weights and both pages' exact extracted text passed.")
