---
title: "PDFium puts U+0002 in place of a hyphen at a line end, and leaves out the line break"
author: Bearyjd
date: 2026-12-23
branch: fix/document-text-search
id: l-abd7cc95
scope: repo
status: active
src: agent
touches:
  - "lib/features/documents/pdf_viewer.dart#pdfLineRects"
---

Page text from pdfrx has infor<U+0002>mation where the page shows infor- and mation on two lines, when a letter comes before the hyphen and a letter or digit after it. After a digit the hyphen and line break stay. So a search for either spelling failed, and code that splits a match into lines at line breaks would draw one box over both lines. SearchableText uses the same character for hyphenated words in the OCR content, so both searches share one pattern. Ruled out: joining the two halves in the text, because then self-employed split over two lines is only found as selfemployed; nothing in the text tells whether the hyphen belongs to the word.
