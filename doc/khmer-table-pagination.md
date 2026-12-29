# KhmerTable: multi-page report and invoice tables

The public text-table helper constructs a native `pw.Table`, each cell
using a non-spanning KhmerText. It supports separate header/body fonts and
styles, optional dictionary wrapping, explicit column widths and alignments,
padding, borders, and alternating row decoration. It repeats the header on
each page with body rows and preserves each complete row.

The table must be a direct MultiPage child. The native table context
controls continuation; an empty bounded fragment is replayed without
painting its header. If two successive fragments cannot fit a row and
its header, the helper fails clearly rather than relying on debug-only
MultiPage.maxPages checks. This intentionally does not split individual
rows or nested cells, and column widths must accommodate a whole
shaping cluster.

Verification:
- 35 unique ordered Khmer/Latin rows with multi-line cells over 12 pages;
  no duplicate/missing IDs and one header on every rendered data page.
- Page with insufficient remaining space contains only preceding content;
  the header and first row appear together on the next page.
- Oversized row throws descriptively in an AOT-compiled Dart executable
  with a bounded timeout (not dependent on debug assertions).
- Empty data and empty cells render; ragged rows and empty headers reject.
- Independent pypdf extraction with `tool/validate_khmer_table_pdf.py`.
