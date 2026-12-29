"""Independent PDF extraction checks for the multi-page table fixtures.

KHMER_TABLE_PDF_OUTPUT=/tmp/table.pdf KHMER_TABLE_DEFER_OUTPUT=/tmp/defer.pdf \
  flutter test test/widgets/khmer_table_test.dart
python3 tool/validate_khmer_table_pdf.py /tmp/table.pdf /tmp/defer.pdf
"""
import re
import sys
from pypdf import PdfReader

table, deferred = (PdfReader(path) for path in sys.argv[1:3])
assert len(table.pages) > 1
rows = []
for page in table.pages:
    text = page.extract_text()
    ids = re.findall(r'ROW-(\d{3})', text)
    assert ids and text.count('HEADER') == 1, text
    assert text.count('ការលក់ទំនិញ') == len(ids), text
    rows.extend(ids)
assert rows == [f'{i:03}' for i in range(1, 36)], rows
assert len(deferred.pages) == 2
assert deferred.pages[0].extract_text() == 'PREFACE'
assert deferred.pages[1].extract_text() == 'HEADER\nBODY សួស្តី'
print(f'{len(table.pages)} pages, 35 unique ordered rows, all headers and first-page deferral verified.')
