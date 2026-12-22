---
title: "A PDF page image the PNG decoder chokes on can throw an Error, not return null"
author: Bearyjd
date: 2026-12-22
branch: fix/fix-compress-lost-pages
id: l-b5b7389f
scope: repo
status: active
src: agent
touches:
  - "lib/core/services/pdf_tools_service.dart#_buildPdf"
---

img.decodePng (image 4.5.4) does not only return null on bad input: on empty data, on some cut-off files and on some files with a damaged byte it throws RangeError. The detail screen only catches Exception, so such a page left no error message. pdf_tools_service checks for the closing IEND chunk before decoding, because this repo does not catch Error subtypes. A file with a damaged byte but an intact ending can still throw RangeError: nothing is written or shared, but no message appears.
