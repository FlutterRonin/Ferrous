# Ferrous TODO

Findings from a full read-through of the codebase (2026-11-26). Items marked ✔ were confirmed directly in the code; the rest come from the review and should be reproduced before fixing.

Tick items as you go: `- [ ]` → `- [x]`.

---

## P0: Data loss and crashes

- [x] ✔ **Batch delete can delete users' original files.** The "also delete files" checkbox starts ticked when any imported book is selected, so linked books' originals get deleted too. Default it to off for linked books, matching the single-book dialog. [library_screen.dart:1833](lib/features/library/library_screen.dart#L1833), [library_state.dart:507-511](lib/features/library/library_state.dart#L507-L511)
- [x] ✔ **MOBI books in non-English text (including Khmer) crash the app.** The table-of-contents window is cut at a byte position that can fall inside a multi-byte character. Snap the cut to a character boundary (`is_char_boundary`) or slice bytes. [mobi.rs:403-405](rust/src/api/mobi.rs#L403-L405)
- [x] **Any Rust panic kills the whole app.** Release builds use `panic = "abort"`. Switch to `unwind` so flutter_rust_bridge can turn panics into Dart errors. [Cargo.toml](rust/Cargo.toml) (`[profile.release]`)
- [x] **A missing PDFium library crashes the app.** Replace `.expect()` with an error that gets returned to Dart. [pdf.rs:102](rust/src/api/pdf.rs#L102)
- [x] **Latent panic in `insert_html_highlight`.** It slices by byte position using character counts. Nothing calls it today, so fix it or delete it. [tts_text.rs:144-150](rust/src/api/tts_text.rs#L144-L150)
- [x] ✔ **Cover generation overwrites reading progress.** It saves a copy of the book taken before the cover pass started. Re-read the book from the box just before `put`. [book_repository.dart:186-218](lib/data/repositories/book_repository.dart#L186-L218)
- [x] **A corrupt reader-settings box is deleted, wiping the user's reader settings.** Back it up or recover it instead. [reader_theme_repository.dart:29-35](lib/data/repositories/reader_theme_repository.dart#L29-L35)

## P1: Broken features

### Reader
- [ ] ✔ **PDF read-aloud stops after the first sentence.** The service sets `stopped` before calling `_onFinished`. Call the callback first, or check a flag other than state. [tts_service.dart:523-525](lib/data/services/tts_service.dart#L523-L525), [pdf_tts_controller.dart:469](lib/features/reader/controllers/pdf_tts_controller.dart#L469)
- [ ] ✔ **EPUB, MOBI and TXT readers leave the system bars hidden after you exit.** Call `exitToNormalMode()` in `dispose`. [epub_reader.dart:115](lib/features/reader/epub_reader.dart#L115), plus mobi_reader and txt_reader
- [ ] ✔ **The CBZ reader shrinks the app-wide image cache** to 10 entries and never restores it. [cbz_reader.dart:40-41](lib/features/reader/cbz_reader.dart#L40-L41)
- [ ] **Pinch-zoom in PDF/CBZ page-curl mode swaps out the widget mid-gesture.** [pdf_page_viewer.dart:425](lib/features/reader/widgets/pdf_page_viewer.dart#L425), [cbz_page_viewer.dart:172](lib/features/reader/widgets/cbz_page_viewer.dart#L172)
- [ ] **Links in MOBI books do nothing.** There is no `onLinkTap`. [mobi_content_viewer.dart](lib/features/reader/widgets/mobi_content_viewer.dart)
- [ ] **MOBI doesn't clear the text selection or prune state on chapter swap.** [mobi_paged_viewer.dart](lib/features/reader/widgets/mobi_paged_viewer.dart)
- [ ] **TXT measures pages without some settings it then renders with** (textAlign, fontWeight, wordSpacing, cssRules), so text can get clipped. [txt_paged_viewer.dart:244-258](lib/features/reader/widgets/txt_paged_viewer.dart#L244-L258)
- [ ] **TXT continuous mode never updates the reading position or progress.** [txt_chapter_controller.dart:672-717](lib/features/reader/controllers/txt_chapter_controller.dart#L672-L717)
- [ ] **Annotations highlight the first match of their text instead of their saved offsets.** [annotation_highlight_helper.dart:147](lib/features/reader/annotation_highlight_helper.dart#L147), [epub_reader.dart:496-501](lib/features/reader/epub_reader.dart#L496-L501)
- [ ] **Reading position can be saved as the chapter start.** When the offset falls between two sentences, `sentenceForOffset` returns `spans.first`. [sentence_utils.dart:96](lib/core/utils/sentence_utils.dart#L96)
- [ ] **The "Unlock" menu item can never be reached**, because the chrome is hidden while the reader is locked. [epub_reader.dart:597](lib/features/reader/epub_reader.dart#L597)
- [ ] **The DOCX reading-mode picker has no effect.** [html_reader_screen.dart:390](lib/features/reader/html_reader_screen.dart#L390)

### Read-aloud
- [ ] **Highlights drift after emoji and other non-BMP characters.** The code mixes UTF-16 offsets and character counts. [normalized_text_map.dart](lib/core/utils/normalized_text_map.dart), [epub_tts_controller.dart:184](lib/features/reader/controllers/epub_tts_controller.dart#L184)
- [ ] **Highlights land one character early in every chunk after the first.** Each chunk is trimmed after its offset is taken. [tts_service.dart:357-410](lib/data/services/tts_service.dart#L357-L410)
- [ ] **If Rust segmentation fails, the whole text is sent as one oversized chunk.** [tts_service.dart:332-336](lib/data/services/tts_service.dart#L332-L336)
- [ ] **Progress is saved to the wrong chapter, and auto-advance goes wrong, when the user scrolls away during speech.** Use `_speakingChapterIndex`. [epub_tts_controller.dart:205,213,226,673](lib/features/reader/controllers/epub_tts_controller.dart#L205) (same in MOBI and TXT)
- [ ] **Continuous mode starts from the wrong place.** The whole-book scroll fraction is applied to the current chapter. [epub_tts_controller.dart:416-420](lib/features/reader/controllers/epub_tts_controller.dart#L416-L420)
- [ ] **The `startTtsFromTap` fallback resets the base offset to 0.** [epub_tts_controller.dart:513,551](lib/features/reader/controllers/epub_tts_controller.dart#L513)
- [ ] **Race in `speak()`:** a late cancel callback can wipe the new chunks. [tts_service.dart:114-119,469-476](lib/data/services/tts_service.dart#L469-L476)

### Library and data
- [ ] **A note on a highlight can't be cleared.** `copyWith` treats `null` as "keep the old value". Add a sentinel or `clearNote` flag; Book and Collection have the same issue. [annotation.dart:59](lib/core/models/annotation.dart#L59)
- [ ] **Single delete never releases the persisted storage grant**, and for linked books it deletes `filePath` instead of the source file. [library_state.dart:537-558](lib/features/library/library_state.dart#L537-L558), [collection_detail_screen.dart:376](lib/features/collections/collection_detail_screen.dart#L376)
- [ ] **A manually chosen layout style reverts on restart while auto-sync is on.** [appearance_screen.dart:104](lib/features/settings/appearance_screen.dart#L104), [theme_controller.dart:26](lib/features/settings/theme_controller.dart#L26)
- [ ] **E-ink mode forces pageFlip and showBookSpine back on at every startup.** [main.dart:155-163](lib/main.dart#L155-L163)
- [ ] **The sort-order toggle uses a stale state snapshot.** [library_screen.dart:1266,1315](lib/features/library/library_screen.dart#L1266)
- [ ] **The "More options" button crashes if the selected book has been filtered out** (`firstWhere` with no fallback). [library_screen.dart:1754](lib/features/library/library_screen.dart#L1754)
- [ ] **Cover generation retries TXT and DOCX books forever** and re-copies them from storage each time. [book_repository.dart:192](lib/data/repositories/book_repository.dart#L192), [covers.rs:201](rust/src/api/covers.rs#L201)
- [ ] **Picked single files are stored alongside folders** in `persisted_uris` and show up as library locations. [SafHandler.kt:379](android/app/src/main/kotlin/com/juansofly/ferrous/SafHandler.kt#L379)
- [ ] **A missing storage mode means "imported" in some places and "linked" in another.** [SafHandler.kt:115,142,729](android/app/src/main/kotlin/com/juansofly/ferrous/SafHandler.kt#L115)
- [ ] **`hasValidPermission` uses a loose substring match** and passes when the path segment is null. [SafHandler.kt:515](android/app/src/main/kotlin/com/juansofly/ferrous/SafHandler.kt#L515)
- [ ] **Imported rescans duplicate files whose size changed and copy without a temp file.** [SafHandler.kt:599-615](android/app/src/main/kotlin/com/juansofly/ferrous/SafHandler.kt#L599-L615)
- [ ] **EPUB/MOBI progress is wrong in the folder book list.** Use `Book.progress`. [location_books_sheet.dart:194](lib/features/settings/library_locations/widgets/location_books_sheet.dart#L194)
- [ ] **Tapping an annotation sets `currentPage = chapterIndex`.** [annotations_hub_screen.dart:242](lib/features/annotations/annotations_hub_screen.dart#L242)
- [ ] **Annotations and collections appear in random order** (Hive iterates by UUID key). Sort them by date. [annotations_hub_screen.dart:83](lib/features/annotations/annotations_hub_screen.dart#L83), [collections_tab.dart:84](lib/features/collections/collections_tab.dart#L84)
- [ ] **Selection mode is invisible in the Cyber Terminal layout.** [dimension_book_views.dart:505](lib/features/library/widgets/dimension_book_views.dart#L505)
- [ ] **The Update button may do nothing on Android 11+.** Add a `<queries>` entry for VIEW https to the manifest. [update_dialog.dart:67](lib/core/widgets/update_dialog.dart#L67)

## P1: Khmer support

- [x] **The read-aloud language is hard-coded to `en-US`.** Detect it from EPUB `dc:language` or the script, add a setting, and warn when no km-KH voice is installed. [tts_service.dart:99](lib/data/services/tts_service.dart#L99)
- [x] **Khmer sentence endings ។ (U+17D4) and ៕ (U+17D5) aren't recognised** as the end of a sentence. [sentence_utils.dart:8-13](lib/core/utils/sentence_utils.dart#L8-L13)
- [x] **Word patterns cut Khmer words apart at every vowel sign.** Add `\p{M}` so they read `[\p{L}\p{M}\p{N}]`. [text_offset_resolver.dart:4](lib/core/utils/text_offset_resolver.dart#L4), [html_tts_highlight_helper.dart:53,409,417](lib/features/reader/html_tts_highlight_helper.dart#L53)
- [x] **The line-split "mid-word" check is Latin-only** (`[\wÀ-ɏ]`). [safe_screen_paginator.dart:1360](lib/core/utils/safe_screen_paginator.dart#L1360)
- [x] **Khmer TXT chapter headings aren't detected.** Add ជំពូក and ភាគ. [txt.rs](rust/src/api/txt.rs)
- [x] **No Khmer reading font to choose from.** Add Noto Serif Khmer, Battambang or Kantumruy Pro.
- [ ] **EPUB `dc:language` is never read.** The read-aloud voice now follows the text's script, but hyphenation and the paginator `languageCode` still default to `en`.
- [ ] *(Later)* Convert legacy Khmer fonts (Limon/ABC) to Unicode for DOCX and PDF.
- [ ] *(Later)* Add translation support (`flutter_localizations` + `.arb`) and a Khmer translation of the interface.

## P1: Privacy and security

- [x] **The README's "zero telemetry / fully offline" claim is false.** Pick one route: make the network use optional, or reword the README.
  - [x] Automatic GitHub update check on every launch: make it opt-in or add a setting. [app_shell.dart:36-47](lib/app/app_shell.dart#L36-L47)
  - [x] `google_fonts` downloads fonts at runtime: interface fonts are now bundled (weights 400–700); reader fonts still download on demand, as decided, and the README says so.
  - [x] TXT Mermaid blocks are sent to mermaid.ink: remove this or make it opt-in. [txt.rs:218,388](rust/src/api/txt.rs#L218)
- [x] ✔ **Hard-coded release keystore password `ferrous_release_key`.** Removed; Gradle now reads `KEYSTORE_PASSWORD` / `KEY_ALIAS` / `KEY_PASSWORD` from env or key.properties. If this is the real keystore, change its *password* (`keytool -storepasswd`) — never rotate the *key*, which would break updates for existing installs. [build.gradle:44-48](android/app/build.gradle#L44-L48)
- [x] **The stats script retries without TLS verification while sending `GITHUB_TOKEN`.** [update_downloads_graph.py:47-49](scripts/update_downloads_graph.py#L47-L49)
- [x] **TXT list prefixes and DOCX image `Target` values go into HTML unescaped.** [txt.rs:343-348](rust/src/api/txt.rs#L343-L348), [docx.rs:126-133](rust/src/api/docx.rs#L126-L133)
- [x] **The dictionary URL inserts the word without encoding it** (`Uri.encodeComponent`), and the request has no timeout. [dictionary_repository.dart:15](lib/data/repositories/dictionary_repository.dart#L15)
- [x] **The log sanitiser doesn't redact `content://` storage URIs.** [diagnostic_logger.dart:37-49](lib/core/services/diagnostic_logger.dart#L37-L49)

## P2: CI and release

- [ ] ✔ **Broken SHA256SUMS link in the release notes.** The quoted heredoc `'EOF'` stops `${REPO}` and `${VERSION}` from expanding. [release.yml:229](.github/workflows/release.yml#L229)
- [ ] **The changelog awk `index($0, ver)` matches 1.4.1 inside 1.4.10.** [release.yml](.github/workflows/release.yml)
- [ ] **The F-Droid recipe is out of date.** It is pinned to v1.4.2 with Rust 1.81, which is too old (the code needs 1.88+), and it downloads prebuilt PDFium at "latest". [fdroid/com.juansofly.ferrous.yml](fdroid/com.juansofly.ferrous.yml)
- [ ] **Version numbers are out of step.** The Rust crate is 1.4.0 vs app 1.4.5, and settings has a fallback version of `'1.1.0'`. [settings_screen.dart:220](lib/features/settings/settings_screen.dart#L220)
- [ ] **Add tests to CI** (`flutter test`, `cargo test`); see Testing below.

## P2: Performance

- [ ] **Pagination runs synchronously on the UI thread and re-measures long paragraphs 2–3 times per page.** [safe_screen_paginator.dart:1240-1401](lib/core/utils/safe_screen_paginator.dart#L1240)
- [ ] **Every spoken word triggers a full HTML re-parse, a database write and a log entry.** [html_tts_highlight_helper.dart:401](lib/features/reader/html_tts_highlight_helper.dart#L401), [epub_tts_controller.dart:207](lib/features/reader/controllers/epub_tts_controller.dart#L207)
- [ ] **Every `BookCover` watches the whole `LibraryState`**, so all covers rebuild on each search keystroke. [book_cover.dart:205](lib/features/library/widgets/book_cover.dart#L205)
- [ ] **The `filteredBooks` cache is never filled**, so the list is re-sorted on every access. [library_state.dart:222-290](lib/features/library/library_state.dart#L222-L290)
- [ ] **Synchronous file I/O (`existsSync`/`lengthSync`) runs during rebuilds and inside the sort comparator.** [book.dart:136-147](lib/core/models/book.dart#L136-L147)
- [ ] **The shimmer animation keeps running at 60 fps in e-ink mode.** [book_cover_shimmer.dart:41](lib/features/library/widgets/book_cover_shimmer.dart#L41)
- [ ] **CBZ ignores `max_width`**, so full-resolution RGBA is sent over FFI. [cbz.rs:271](rust/src/api/cbz.rs#L271)
- [ ] **Leftover `[CBR-DIAG]` debug output hashes every CBR page.** [cbz.rs:229-239](rust/src/api/cbz.rs#L229-L239)
- [ ] **Opening a new PDF holds the pool's global lock while the file loads.** [pdf.rs:251-272](rust/src/api/pdf.rs#L251-L272)
- [ ] **The MOBI parser re-reads the whole file and recompiles its regexes on every call.** [mobi.rs](rust/src/api/mobi.rs)
- [ ] **DOCX images are extracted next to the source file on every open.** Move them to the cache folder. [docx.rs:655](rust/src/api/docx.rs#L655)
- [ ] **The paginator cache labelled LRU is actually FIFO**, and its key uses `cssRules.length`. [safe_screen_paginator.dart:193,977](lib/core/utils/safe_screen_paginator.dart#L193)
- [ ] **The PDF render watchdog never actually restarts rendering.** [pdf_page_controller.dart:714-721](lib/features/reader/controllers/pdf_page_controller.dart#L714-L721)

## P2: Lifecycle and leaks

- [ ] **Add a `_disposed` guard before `notifyListeners`** in the EPUB/MOBI/TXT/CBZ controllers and their post-frame callbacks.
- [ ] **Add `mounted` checks after awaits** in [html_reader_screen.dart:230,246](lib/features/reader/html_reader_screen.dart#L230).
- [ ] **Dispose the `TapGestureRecognizer`s created in build** (the content viewers and html_reader_screen).
- [ ] **Dispose leaked controllers:**
  - ScrollController in [epub_reader.dart:328](lib/features/reader/epub_reader.dart#L328) (and MOBI/TXT)
  - TextEditingController at `:455`
  - [pdf_toc_sheet.dart:359](lib/features/reader/widgets/pdf_toc_sheet.dart#L359)
  - [add_to_collection_dialog.dart:201](lib/core/widgets/add_to_collection_dialog.dart#L201)
  - [collections_tab.dart:315](lib/features/collections/collections_tab.dart#L315)
- [ ] **TXT disposes its `PageController` while it is still attached.** [txt_paged_viewer.dart:294](lib/features/reader/widgets/txt_paged_viewer.dart#L294)
- [ ] **Scroll controller disposed while it still has clients** in `prepareForContinuousMode`. [epub_chapter_controller.dart:680](lib/features/reader/controllers/epub_chapter_controller.dart#L680)
- [ ] **CBZ thumbnails hand out shared `ui.Image` objects without cloning, then dispose them on eviction.** [cbz_thumbnail_service.dart:260,336](lib/features/reader/services/cbz_thumbnail_service.dart#L260)

## P3: Refactor and duplication

- [ ] **Merge the EPUB, MOBI and TXT readers into one HTML reader** with a per-format `ChapterSource` adapter (about 5k duplicate lines):
  - [ ] chapter controllers (EPUB and MOBI share about 800 identical lines)
  - [ ] read-aloud controllers (EPUB and MOBI are identical apart from comments)
  - [ ] reader screens, paged/continuous/content viewers, top bars and bottom controls
- [ ] **Keep one `_stampProseMarkers`** (there are three copies).
- [ ] **Move DOCX onto `HtmlTtsHighlightHelper`** and delete the forked `_buildHighlightedHtmlAround`.
- [ ] **Split `library_screen.dart`** (2,154 lines) into the filter dialog, batch-delete dialog and sliver views.
- [ ] **Replace about 718 hard-coded hex colours and `isEInk` branches with `EInkTokens`/theme tokens.**
- [ ] **Remove dead code:**
  - Rust: `scan_library`, `hello_world`
  - Dart: `ReaderShell`, `HighlightedTextView`, `apple_books_page_curl.dart`, `ReadingProgressTracker`, `buildPdfDocumentText`, `showDictionaryDialog` (or wire it up)
  - Kotlin: `cleanupCache`
  - Unused `RealisticPageTurn` parameters
- [ ] **Resolve the Hive codegen situation.**
  - `reader_theme_config.g.dart` was edited by hand, so `build_runner` would erase the changes.
  - `hive_ce_generator` doesn't match the runtime `hive` package.
  - The `@HiveType` annotations on hand-written adapters do nothing.
- [ ] **Make adapter reads of Book fields 0–6 and of Annotation/Collection null-safe** to make future schema migrations easier.

## P3: Testing

- [ ] Rust unit tests: MOBI parsing (including non-ASCII/Khmer), TXT encoding and chapter detection, DOCX→HTML, `tts_text` offsets.
- [ ] Dart unit tests: `sentence_utils`, `normalized_text_map`, `TextOffsetResolver`, `HtmlTtsHighlightHelper`.
- [ ] Paginator tests: page offsets must line up with `extractPlainText` offsets.
- [ ] Sample-book folder: EPUB, MOBI, TXT and DOCX in English, Khmer, and text with emoji.
- [ ] Run `flutter test` and `cargo test` in CI.
