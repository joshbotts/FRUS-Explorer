---
paths:
  - "FRUSExplorerUITests/**"
  - "Planning/UI-Test-Destinations-Runbook.md"
---

# UI suites: the index, and the five rules for every UI run

Claude Code loads this file when a session reads or edits a file its `paths` name. A session that
only runs a suite, and a lane's agent, read it first (`CLAUDE.md`, *UI suites*). The table and the
rules under it were moved here from `CLAUDE.md`'s *Build & Test Commands* on 2026-11-26.

Add a new suite's row here and its entry to `Planning/UI-Test-Destinations-Runbook.md`. Claude Code
reads only the first 40,000 characters of a file like this one, so a row holds what a run is read
against and no more: **the devices, the counts, the skips, the time to allow, and what the run needs
first** (a fresh boot, each test alone, a volume that isn't on the simulator). What the suite checks,
how it reads the screen, what it measured and which code it fails on go in its entry. Until L181
(2026-12-28) the rows said most of that a second time, and the file stood 64 characters under the
limit. Most rows are now under 250 characters.

**UI suites: which devices, and where the detail is.** One destination gives one idiom's tests, and
a suite that self-skips on the wrong device reports green. Each suite's full entry is in
`Planning/UI-Test-Destinations-Runbook.md`: why it needs those devices, the counts and skips to
expect, what it measured on the unfixed code, and the exact commands. **Read a suite's entry before
you run it, change it or read its result as a guard** (`grep -n '<SuiteName>'` finds it). The table
is the index, not the entry.

| Suite (name the TYPE in `-only-testing`) | Run it on | Expect |
|---|---|---|
| `UIObstructionTests` | iPhone 17 and iPad Pro 13-inch (M5); scenarios 6b (*Working on:*), 14a and 14b (the paged tab bar) on iPad mini (A17 Pro), `OS=27.0`, in Full Screen Apps | 20 tests: 12 skipped on the iPhone and 6 on the iPad Pro; scenarios 4 (#238) and 6b are iPad-only; 14a and 14b skip on both; 3 passed on the mini (the entry has their names) |
| `BrowseNestedSectionTests` | iPad Pro 13-inch (M5) and iPhone 17; `testLevelStateSurvivesTheTwoPaneGate` on iPad mini (A17 Pro), `OS=27.0` | 13 tests: 3 skipped on the iPad, 4 on the iPhone; allow 600 s a test on the iPhone and 1,500 on the iPad, which takes both allowance flags |
| `TopicIndexArrivalTests` | iPad Pro 13-inch (M5), two-pane, and iPhone 17 | 3 passed on each; it never skips, so one device alone is not the guard |
| `CollectionEditorTitleTests` | iPhone 17 and iPad Pro 13-inch (M5); iPad Air 11-inch (M4), `OS=26.5` | 9 tests: 0, 3 and 3 skipped; allow 600 s a test |
| `CollectionProseRowRestTests` (in `CollectionEditorTitleTests.swift`) | iPad Air 11-inch (M4) and iPhone Air, both `OS=26.5` | 5 tests, 0 skipped on each; allow 600 s a test |
| `CollectionFollowsOtherDevicesTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 (`OS=27.0`) and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; guards the other device's words, and not its added row, which `OtherWritersTests` holds under iOS 27.0; allow 600 s a test |
| `CollectionListManagementTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 4 tests, 0 skipped on each; never skips; allow 600 s a test |
| `CollectionRowDeleteTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; allow 600 s a test |
| `CollectionListSwipeDeleteTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17, `OS=27.2` and `OS=27.0`, and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s a test |
| `VolumeScopeSwipeDeleteTests` (in `CustomScopeSaveTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5), `OS=27.2` | 1 test, 1 passed on each; never skips; a control; allow 600 s |
| `SettingsDeleteQuestionTests` | iPhone 17 and iPad Pro 13-inch (M5) | 9 tests, 9 passed on each; never skips; allow 900 s a test |
| `SettingsRowTouchTests` (same file) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips where a NARA key is stored; allow 600 s |
| `SettingsRowActionsVoiceOverTests` (same file) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it; allow 600 s |
| `CollectionFactsAccessibilityTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests, 3 passed on each; never skips; allow 900 s a test |
| `CollectionTemplateStepsTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests, 3 passed on each; never skips; allow 600 s a test |
| `CollectionInspectorSwitchNamesTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s |
| `CollectionTemplateFitTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 4 tests, 4 passed on each; never skips; allow 900 s a test |
| `CollectionSectionPillHitAreaTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s |
| `CollectionTemplateLineAnnouncementTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it; allow 600 s |
| `CollectionCoverageLineTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; needs no volume and no index; allow 600 s |
| `CollectionTemplateActionsTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; needs no volume and no index; allow 600 s a test |
| `CollectionTemplateActionNamesTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests; skips below iOS 27; run each test alone, on a simulator shut down before it; allow 600 s a test |
| `CollectionInspectorOpenDocumentTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips |
| `CollectionHeadnoteWriterChipTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s |
| `CollectionHeadnoteWriteYourOwnTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17, and iPad Pro 13-inch (M5) under `OS=27.2`, each booted first | 3 tests, 3 passed on each; never skips; needs Apple Intelligence on the simulator's Mac; pass both allowance flags at 900 |
| `CollectionSettingsColumnTests` (in `CollectionEditorTitleTests.swift`) | iPad Pro 13-inch (M5), in Full Screen Apps | 10 tests, 10 passed; an iPhone skips; boot the iPad first; allow 900 s a test |
| `CollectionOpeningCardTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5), in portrait | 3 tests, 3 passed on each; never skips; allow 900 s a test |
| `CollectionListExportTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; allow 600 s a test |
| `CollectionExportSheetFitTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPhone SE (3rd generation), `OS=27.0` | 3 tests, 3 passed on each; iPhone-only, self-skips at iPad width; allow 600 s a test |
| `CollectionExportMenuTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; allow 600 s a test |
| `MenuRowTouchTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests: 3 passed on the iPhone, 2 and 1 skipped on the iPad; allow 600 s a test |
| `CollectionHighlightChoiceTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; needs no volume and no index; allow 600 s |
| `CollectionListRowActionsTests` (in `CollectionEditorTitleTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it; allow 600 s |
| `SelectionEditMenuTests` (in `ResearchReadingStaysInTabTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 6 tests, 6 passed on each (4 until L207); never skips; green on iPhone 17 under 26.5 too |
| `NoteEditorUnsavedChangesTests` (in `ResearchReadingStaysInTabTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests, 3 passed on each; never skips; on a simulator just booted, run one test first |
| `AllNotesFollowsOtherDevicesTests` (in `ResearchReadingStaysInTabTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s a test |
| `AddToCollectionAnnouncementTests` (in `ResearchReadingStaysInTabTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it |
| `RailAtCompactWidthTests` (in `ResearchReadingStaysInTabTests.swift`) | iPad Pro 13-inch (M5); its narrowing test and its two Read tests in Windowed Apps | 5 tests, 5 passed; iPad only (an iPhone skips); the narrowing and resizing tests skip where the window can't be resized, and the two Read tests under 1,100 pt; leaves the stored rail setting on; allow 900 s |
| `ReaderAtLargeTextTests` (in `ResearchReadingStaysInTabTests.swift`) | iPhone 17 and iPhone SE (3rd generation), `OS=27.0` | 3 tests, 3 passed on each; iPhone only (an iPad skips); allow 600 s a test |
| `RailHeadHitAreaTests` (same file) | iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` in Full Screen Apps | 1 test, 1 passed on each; nothing skips; allow 600 s |
| `FacetsAtCompactWidthTests` (in `ResearchReadingStaysInTabTests.swift`) | iPad Pro 13-inch (M5), in Windowed Apps | 2 tests, 2 passed; iPad only (an iPhone skips); allow 900 s |
| `ResearchReadingStaysInTabTests` | iPhone 17 and iPad Pro 13-inch (M5); `testReadingSurvivesTheWindowCrossingTheTwoPaneWidth` on iPad mini (A17 Pro), `OS=27.0`, in Full Screen Apps | 3 tests: 2 skipped on the iPhone and 2 on the iPad Pro, where that test skips on both; it rotates across Research's 820 pt gate: 1 passed on the mini |
| `ResearchReadingDepthTests` | iPad mini (A17 Pro), `OS=27.0` | skips on an iPad whose portrait is already two-pane |
| `AnalyticsKeyboardTests`, `KeyboardDismissBarReachTests`, `ToolbarOverflowAccessibilityTests` | iPad mini (A17 Pro), `OS=27.0`; `KeyboardDismissBarReachTests`' year-range test on `OS=26.5` as well | 9 tests, 0 skipped; four skip on a mini that draws no software keyboard; green on iPhone 17 and iPad Pro 13-inch too, but only the mini guards #1279 |
| `YearRangeFieldWidthTests` | iPhone 17 and iPhone SE (3rd generation), `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` | 6 tests, 6 passed on each; never skips; needs no volume and no index; reads the box from pictures, so read its attachments when one fails; allow 300 s a test |
| `SearchActionsBarFitTests` | iPhone 17 and iPhone SE (3rd generation), iOS 27 | iPhone-only; self-skips at iPad width |
| `SearchTipsSheetTests` | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests: 5 passed on the iPhone; 2 skipped on the iPad, the two at the largest text size; allow 600 s a test |
| `SearchHitAreaTests` (in `SearchTipsSheetTests.swift`) | iPhone 17, iPhone SE (3rd generation) and iPad Pro 13-inch (M5) | 10 tests, 10 passed on each; never skips; the menus' four are the guard, and the buttons' six pass without their hidden twins too; allow 600 s a test |
| `AuxWindowCloseTests` | iPad Pro 13-inch (M5), `OS=27.2`, in Windowed Apps, made for the run | 17 tests, 16 passed and 1 skipped: `testAWindowClosedWithDoneIsNotBackAtTheNextLaunch`, which is run alone on the iPad erased again; iPad-only; the floating window's case skips in Full Screen Apps; which cases guard depends on the multitasking mode; allow 720 s |
| `IPadMenuBarUITests` | iPad Pro 13-inch (M5), `OS=27.2`, in Windowed Apps, on a fresh boot left to settle, the whole suite; and `testAKeyboardFromTheStartOpensEachTab` and `testTheMenusComeBackAsAToolsWindowCloses` again in Full Screen Apps | 6 tests, 6 passed; an iPhone skips; allow 600 s a test |
| `VolumeRemovalTests` | an iPad on iOS 27 and one on iOS 26, full screen | 8 tests, 0 skipped; an iPhone skips the 2 popover-anchor tests |
| `UpdateReviewNewDocumentsTests` (in `VolumeRemovalTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s |
| `BrowseFilterWordsTests` (in `VolumeRemovalTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; allow 600 s a test |
| `NewVolumeNoteTests` | iPhone 17 and iPad Pro 13-inch (M5), each without `frus1981-88v16` | 4 tests, 4 passed on each; never skips; allow 600 s a test |
| `DownloadCancelAllTests` (in `VolumeRemovalTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; allow 600 s a test |
| `OnboardingBackCancelsDownloadsTests` (in `VolumeRemovalTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s a test |
| `OnboardingTextSizeFitTests` (in `VolumeRemovalTests.swift`) | iPhone SE (3rd generation) and iPhone 17, `OS=27.0` | 5 tests, 5 passed on each; never skips; allow 600 s a test |
| `ResearchSidebarSelectionTests` | iPad Pro 13-inch or iPad Air 13-inch | 2 tests, 0 skipped; an iPhone run is a skip |
| `ResearchColumnTitleTests` (in `ResearchReadingStaysInTabTests.swift`) | iPad Pro 13-inch (M5) | 2 tests, 2 passed; an iPhone, or a content area under 820 pt, skips both; allow 600 s a test |
| `BrowseRootSelectionTests` (in `TwoPaneDocumentTests.swift`) | the same 13-inch iPads | 4 tests, 0 skipped; an iPhone run is a skip |
| `ClusterPageNameTests` (in `TwoPaneDocumentTests.swift`) | iPad Pro 13-inch (M5) and iPhone 17 | 2 tests, 1 passed and 1 skipped on each: each device skips the other's case, so one device alone is not the guard; the iPad's case skips where Browse, in either tab-bar representation, has under 820 pt; allow 600 s a test |
| `BrowsePageNameTests` (in `TwoPaneDocumentTests.swift`) | iPad Pro 13-inch (M5) and iPhone 17 | 6 tests: 6 passed on the iPad; on the iPhone 5 passed and 1 skipped, the era's list; the iPad's run is the guard, and the iPhone's a control; on the iPad a case skips as `ClusterPageNameTests`' does; allow 600 s a test |
| `TwoPaneDocumentTests` | iPad Pro 13-inch (M5) | 1 test, 1 passed; skips on an iPhone, and where Browse has one column; allow 600 s |
| `CrossReferenceMatrixScrollTests` (in `AnalyticsRotationTests.swift`) | iPad Pro 11-inch (M5) and iPhone 17 | 5 tests: 1 skipped on the iPad, 2 on the iPhone |
| `CrossReferenceRankingChartTests` (same file) | any iPhone or iPad | 4 tests, 4 passed; never skips; the bars' counts are guarded on iOS 27 alone |
| `BrowseWithinScopeTests` | iPad Pro 11-inch (M5) and iPhone 17 Pro, both `OS=26.4` | 3 passed on each; neither is a control |
| `SummarizationPromptCopyTests` | iPhone 17 or iPad Pro 11-inch (M5) | 1 test, 1 passed on each; never skips; its test must stay the pane's first action |
| `AnalyticsCompareFromTableTests` | iPhone 17 or iPad mini (A17 Pro), `OS=27.0` | 1 test, 1 passed on each; never skips; needs no index |
| `ArchivalFlowsFilesTests` (same file) | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests, 5 passed on each (4 until row L215); never skips; needs no volume; the iPad under 27.2 |
| `ChartStopsTests` (same file) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; needs no volume; the iPad under 27.2 |
| `TabShellBannerClearanceTests` | iPhone 17 and iPad Pro 11-inch (M5); its People tagged scenario on iPad Pro 13-inch (M5) as well | 7 tests: 1 skipped on the iPhone, 0 on the 11-inch, and 2 on a 13-inch, whose lists end above the banner; allow 600 s a test on an iPad, and run the People tagged scenario alone on an iPad booted for it (#1620) |
| `SearchResultAddToCollectionTests` | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; only the iPad's wide sheet guards the picker row's tap |
| `SearchResultVoiceOverTests` | iPhone 17 and iPad Pro 13-inch (M5) | 4 tests; nothing skips under iOS 27 (three skip below it); run each test alone, on a simulator shut down before it: 1 passed each; a run of the whole suite passes its first test and skips the other three; allow 600 s a test |
| `MeaningResultsSeamTests` | iPhone 17 and iPad Pro 13-inch (M5), `OS=27.0` or `27.2` | 5 tests, 5 passed on each; never skips; needs no search model; allow 600 s a test when the Mac is busy; on a simulator just booted, run one test first, and leave the app installed |
| `FilterVolumeListTests` (in `MeaningResultsSeamTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips |
| `FilterSheetDoneTests` (in `MeaningResultsSeamTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests, 3 passed on each; never skips; leave the app installed; allow 600 s a test |
| `FilterDateRangeHandOffTests` (in `MeaningResultsSeamTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 2 tests, 2 passed on each; never skips; on the iPad run each test alone on a fresh boot; on both leave the app installed; allow 600 s a test |
| `ChronologyRangeHandOffTests`, `ChronologyRangeSaveTests` (in `ChronologyRangeTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 4 and 2 tests, 6 passed on each; never skips; on the iPad run each test alone on a fresh boot with the app uninstalled first, and the save test under 27.2; allow 600 s a test |
| `ChronologyFirstRangeTests` (in `ChronologyRangeTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; the iPhone's run is a control; on the iPad run it on a fresh boot; allow 600 s |
| `WorkingCorpusCloudUITests` | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests, 5 passed on each; never skips; allow 600 s a test |
| `WorkingCorpusCombineUITests` | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests, 3 passed on each; never skips; allow 600 s a test |
| `WorkingCorpusSetsUITests` | iPhone 17 and iPad Pro 13-inch (M5) | 3 tests; never skips; allow 600 s a test |
| `SeriesMapsViewsTests` | iPad Pro 13-inch (M5), `OS=27.2`, in Windowed Apps; iPhone 17, `OS=27.0`; and iPhone SE (3rd generation), `OS=27.0`, by its id (`0D979960…`, named *A5L4 iPhone SE (3rd generation)* on this Mac) | 9 tests: on the iPad 7 run, each alone on a fresh boot of an erased simulator, and the iPhone's two skip; on an iPhone 8 run and the narrowed window's case skips, so no one device is the guard; an iPad in Full Screen Apps skips that case too, and a skip is not a pass; the case of *Dates* runs under 26.5 too; allow 900 s a test (#2252) |
| `ResearchRailMapsTests` | iPhone 17 and iPad Pro 13-inch (M5), each iPad test alone on a fresh boot | 4 tests, 4 passed on each; never skips; allow 600 s |
| `ResearchRailHighlightsTests` | iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` | 4 tests, 4 passed on each; the swipe's skips below iOS 27, and only the iPhone's run guards against a full swipe that removes by itself; allow 600 s |
| `SemanticMapReaderSetScopeTests` (in `WorkingCorpusCloudUITests.swift`) | iPad Pro 13-inch (M5), alone on a fresh boot, and iPhone 17 | 1 test, 1 passed on each; never skips; allow 600 s |
| `SearchBulkActionsTests` | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests, 5 passed on each; never skips; allow 600 s a test when the Mac is busy; on a simulator just booted, run one test first |
| `SearchFirstPageScreenTests` (in `SearchBulkActionsTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests: 1 skipped on the iPhone; allow 600 s a test |
| `ResultSelectionBarFitTests` (in `SearchBulkActionsTests.swift`) | iPhone 17 and iPhone SE (3rd generation), `OS=27.0` | 6 tests, 6 passed on each; iPhone-only, self-skips at iPad width; on a simulator just booted, run one test first |
| `SearchWithinResultsTests` | iPhone 17 and iPad Pro 13-inch (M5) | 7 tests, 7 passed on each; never skips; needs no search model; allow 600 s a test; on a simulator just booted, run one test first |
| `SearchLayerBaseRowFitTests` (in `SearchWithinResultsTests.swift`) | iPhone 17 and iPhone SE (3rd generation), `OS=27.0` | 5 tests, 5 passed on each; iPhone-only, self-skips at iPad width; allow 600 s a test |
| `SearchOnItsSideTests` (in `SearchWithinResultsTests.swift`) | iPhone SE (3rd generation) and iPhone 17, `OS=27.0` | 9 tests, 9 passed on each; iPhone-only, self-skips at iPad width; turns the phone; allow 300 s a test |
| `SaveSearchSheetTests` (in `SearchWithinResultsTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; its test must stay the launch's first Save this search; allow 600 s a test |
| `SearchWithinTheWholeMatchTests` (in `SearchWithinResultsTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s a test |
| `MeaningStripFitTests` (in `MeaningResultsSeamTests.swift`) | iPhone 17 and iPhone SE (3rd generation), `OS=27.0` | 6 tests, 6 passed on each; iPhone-only, self-skips at iPad width; needs no search model |
| `VolumeAnnotationsSectionTests` | iPhone 17 and iPad Pro 13-inch (M5) | 7 tests, 7 passed on each; never skips; *Soviet Union* must not be downloaded; allow 600 s a test |
| `VolumeSectionFoldVoiceOverTests` (in `VolumeAnnotationsSectionTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it; allow 600 s |
| `VolumeDownloadFailureTests` (in `VolumeAnnotationsSectionTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; *Soviet Union* (`frus1961-63v05`) must not be on the simulator; allow 600 s a test |
| `VolumeDownloadFailureAnnouncementTests` (in `VolumeAnnotationsSectionTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; skips below iOS 27; run it alone, on a simulator shut down before it; allow 600 s a test |
| `VolumeBarTitleTests` (in `VolumeAnnotationsSectionTests.swift`) | iPhone 17 and iPad Pro 13-inch (M5), upright, in Windowed Apps | 4 tests: on the iPhone 3 passed and 1 skipped (the narrow window), on the iPad 4 passed; the iPhone guards #2261 and the iPad #2318; allow 600 s |
| `AnnotationsAxisBrowseTests` | iPhone 17 and iPad Pro 13-inch (M5) | 5 tests: 1 skipped on the iPhone (the matrix), 0 on the iPad; run it with `VolumeAnnotationsSectionTests` |
| `IndexSeeLinkTests` | iPhone 17 and iPad Pro 13-inch (M5) | 1 test, 1 passed on each; never skips; allow 600 s a test |
| `ScreenTextCensusTests` | iPhone 17 and iPad Pro 13-inch (M5), booted first; once a release | 4 tests, 4 passed on each, all 18 stops reached; a record, not a guard; export its attachments into `Docs/EditableContent/Census/<release>/`; allow 600 s a test |
| `ArchivesVisitPlanTests` | iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` | 9 tests; never skips; allow 600 s a test; remove the app first, since a library it's indexing takes a test's taps |
| `EditingWhileIndexingTests` (in `ArchivesVisitPlanTests.swift`) | iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` | 6 tests, 6 passed on each; never skips; needs no library; allow 600 s a test |
| `ProjectHomePlanVisitGateTests` | iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2` | 1 test, 1 passed on each; never skips; needs no volume and no index; allow 600 s |
| `WordCloudLensTests`, `NaturalLanguageReadinessWarmUpTests` (unit target) | iPad Pro 13-inch (M5), `OS=27.0` | a guard only on iOS 27.0; a control elsewhere |

Five rules hold for every UI run, and the runbook gives the measurement behind each:

- **Name the test type, not its file.** An `-only-testing` name that matches nothing runs zero tests
  and reports green, so read the test count back.
- **A device name does not name an OS.** This Mac has one of each device per installed runtime
  (iOS 26.3, 26.4, 26.5, 27.0, 27.2): pin `OS=` or a UDID. **Where a row names none, run an iPhone
  and the iPad mini (A17 Pro) under 27.0, and any other iPad under 27.2**: under 27.0 an iPad Pro's
  `backboardd` has aborted in Metal (#2253), and the mini's as one of two windows was dragged or closed. A row assumes a fresh
  simulator, booted first: no windows or volumes left by earlier runs, and an iPad in Full Screen
  Apps unless the row names Windowed Apps, where a 27.2 iPad opens a window at the screen's
  width, and can reopen one an earlier run narrowed at that width, until the simulator is erased.
  A simulator carries state between runs (the tab-sidebar representation, the scene's saved state,
  windows left open), so when a failure follows one simulator, suspect that before the OS. In a
  long run, boot afresh after two suites, and read the wallpaper store's size (#2252).
- **On iOS 27 pass `-test-timeouts-enabled YES -maximum-test-execution-time-allowance 300`**, so a
  stall ends the run. A suite that measures a screen at rest sets `FRUS_UI_TEST_DISABLE_ANIMATIONS=1`.
- **A suite that opens a presentation closes it in `tearDown`** with
  `UITestPresentation.dismissAnyPresentation(in:)`. Terminating the app is not enough: the next
  launch restores what the last one had open. The app's own guide, which opens by itself while a queue is
  indexed, stays closed in a UI test (row L200) unless the launch sets `FRUS_UI_TEST_SHOW_GUIDE=1`. Since L125 (#2214) an iPad simulator under iOS 27.2
  opens on the window left in front, as itself. Before, that window came back as a main one, which
  hid a miss. After a run stopped partway, uninstall the app from that simulator.
- **A test that opens on the onboarding wizard was handed another process.** A Live Activity
  dismissed while the app is not running makes the system open the app in the background, and a
  launch that arrives then gets that process, without the suite's arguments. A test's process starts
  none (`LiveActivityPolicy`); the tests of a build older than 2026-10-11 can leave one, and so can
  the app killed while it indexes, until the app is next launched, which ends it (#1642). Tapping
  Allow on the Lock Screen's Live Activities prompt opens the app in the background too.
  `TabBarNavigator` names it in the failure: run again.
