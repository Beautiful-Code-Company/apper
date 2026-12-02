# Clean Photo 1.1 build 3: Smart text + IDs and cards

The user chose (2 Dec): Smart text + IDs and cards. Apply to the Mac project "Claude test/Apper/CleanPhoto" (it is newer than this folder; merge, don't overwrite blindly).

1. Replace `Services/SmartBlur.swift` with the one in this folder. New: `Finding.Kind` is now `document, face, sensitiveText, code, otherText` plus `Kind.defaultOn` (everything except otherText). New `TextCheck` (NSDataDetector + NLTagger names + plate/house-number/card rules). Card and paper detection (VNDetectRectanglesRequest + VNDetectDocumentSegmentationRequest).
2. `CleanModel`: every place that sets `blurredKinds = Set(Finding.Kind.allCases)` must use `Finding.Kind.defaultOn`.
3. `PrivacyParts.swift` titles and icons:
   - document: "IDs and cards", `creditcard`
   - face: "Faces", `face.dashed`
   - sensitiveText: "Plates, addresses, names", `number`
   - code: "QR and barcodes", `qrcode`
   - otherText: "Other text", `textformat` (switch is off by default)
4. Privacy tab and share extension: when a `.document` finding exists, show one short line above the "In the picture" card, centered, using the existing Kjerne notice/tag style (no new variant): "This photo shows a card or document. It is hidden." Kind rows list order = `Finding.Kind.allCases`. The "Other text" row shows only when count > 0.
5. Update the empty-state line to: "Blurs faces, number plates, addresses and cards."
6. Build 3 (version stays 1.1). Build app + CleanShare in Debug and Release, run sjekk_regler.sh, install on the iPhone.
7. Test with real photos if any: a car with a plate, a T-shirt with print (should stay sharp), a bank card on a table (hidden whole).
