# E-555 — FlutterFlow UI manual backup

Voice-Activated Profit and Loss Tracking for Micro-Entrepreneurs in Samarahan.
KMK3323 HCI group project (UNIMAS). UI checkpoint: 6 December 2026.

This is a partial manual source backup for handover, not a full Flutter export or a standalone runnable app. FlutterFlow remains the source of truth. No generated FlutterFlow framework files, pubspec, platform project, credentials, or database are included.

## Included and verification status
- 9 widget source files, plus a reference index.dart export manifest and project documentation.
- HistoryScreen, ReportScreen and SettingsScreen: copied from previously supplied source.
- ManualTransactionScreen and VoiceRecordScreen: recovered from supplied source and updated to reproduce the latest demo save trigger and validation.
- E555HomeScreen and UserGuideScreen: reconstructed from the latest code in the conversation; formatting differs. No byte-for-byte comparison against the live editor was possible.
- E555NavBar and FinancialCard: supplied widget bodies included, with standard FlutterFlow imports restored. The duplicate FinancialCard class in the supplied text was included only once.
- The reconstructed files have not been compiled as a package. The live project's UI tests were reported successful by its developer, not independently rerun on this backup.

## Restore in FlutterFlow
See `docs/project_structure.md`, `docs/app_state.md`, `docs/navigation.md`, `docs/integration_guide.md` and `docs/testing.md`. Preserve automatic imports and create the named custom widgets. Do not paste index.dart as a widget; FlutterFlow generates its own export file. Verify routes against the live project.

## Scope
UI/interaction prototype. Actual storage, speech recognition, parsing, calculation and PDF are not implemented. The existing success notification is explicitly labeled demo. Do not deploy as a real financial tracker without integrating and testing actual functionality.
