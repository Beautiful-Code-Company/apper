# Clean Photo 1.1: Smart Blur + Clean & Share

Integration guide for the Mac copy of Clean Photo (newest source is on the Mac, not in /mnt/project-files/clean-photo/CleanPhoto, which is from 28.11).

## New and changed files (in this folder)
- `CleanPhoto/Services/SmartBlur.swift` NEW. Vision on device: faces (VNDetectFaceRectanglesRequest), text (VNRecognizeTextRequest), QR/barcodes (VNDetectBarcodesRequest). Blur = CIPixellate + CIGaussianBlur through a mask.
- `CleanPhoto/Services/CleanModel.swift` REPLACES the old one. Adds `preview`, `findings`, `blurredKinds`, `keptVisible`, scan after load, blur applied in `makeCleanFiles`.
- `CleanPhoto/Views/PrivacyTab.swift` NEW, replaces `Views/CleanTab.swift` (delete CleanTab.swift).
- `CleanPhoto/Views/PrivacyParts.swift` NEW. Views shared by the tab and the extension.
- `CleanShare/` NEW share extension target: `ShareViewController.swift`, `ShareView.swift`, `Info.plist`.

## Steps on the Mac
1. Copy the files above into the Mac project. Keep any newer fixes from the Mac version of CleanTab.swift (large-text fix from 29.11) by carrying them into PrivacyTab.swift.
2. In `CleanPhotoApp.swift`: tab 1 becomes `PrivacyTab()` with `Label("Privacy", systemImage: "eye.slash")`.
3. Adapt to the Mac's current Kjerne (29.11 rules: SF Pro only, no mono/dot-matrix, chips/tags, secondary buttons). If `KBadge`, `KFont.*`, `kToggleTint` etc. were renamed, use the current names. Don't add new variants.
4. Add target: File > New > Target > Share Extension, name `CleanShare`, bundle id `com.beautifulcodecompany.cleanphoto.share`, iOS 17, same team. Delete the template's storyboard and replace its files with `CleanShare/`. Info.plist from this folder (no storyboard key, principal class ShareViewController). Set `INFOPLIST_KEY_NSPhotoLibraryAddUsageDescription` = "Clean Photo saves finished images to your photo library." and `INFOPLIST_KEY_CFBundleDisplayName` = "Clean Photo" on the extension.
5. Target membership for the extension (Xcode sync-group exceptions): Kjerne/*, Services/SmartBlur.swift, Services/CleanModel.swift, Services/ImageIO+Helpers.swift, Services/PhotoExport.swift, Services/AppConfig.swift, Views/Shared.swift, Views/PrivacyParts.swift. Add a PrivacyInfo.xcprivacy copy to the extension if the app's one lists required-reason APIs.
6. Build both, install on the iPhone 12 Pro. Test: Privacy tab with a photo with a face + a number plate + location; tap areas; save; share from Photos > Share > Clean Photo (may need "Edit Actions" to show it the first time).
7. Bump version to 1.1 (build +1). Re-take the Privacy screenshot for App Store (1206x2622).

## Product decisions
- Smart Blur is free on single photos (shows the AI value). Pro: many photos at once (50 in app, 10 in the share sheet).
- English only.
