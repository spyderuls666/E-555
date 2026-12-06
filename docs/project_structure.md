# Project structure

Project: E-555 MANUAL (`e-555manual-b48r8x`). 7 pages, 9 custom widgets, no old TutorialManual component. Source backup excludes deleted testing page E555HomeScreen (not the widget), SahkanRekodPage and VerifyTransactionScreen.

| Page | Widget | Route |
|---|---|---|
| HomePage | E555HomeScreen | /homePage |
| LaporanPage | ReportScreen | /laporanPage |
| PanduanPage | UserGuideScreen | /panduanPage |
| RekodManualPage | ManualTransactionScreen | /rekodManualPage |
| RekodSuaraPage | VoiceRecordScreen | /rekodSuaraPage |
| SejarahPage | HistoryScreen | /sejarahPage |
| TetapanPage | SettingsScreen | /tetapanPage |

Shared widgets: E555NavBar (width, height, required int activeIndex), FinancialCard (width, height). Both widget bodies supplied by the project developer are included.

Custom widgets have standard width and height. E555HomeScreen has optional nullable Boolean `startTutorial` (not list), bound to HomePage optional Boolean page parameter `showTutorial` (default false). Other screen widgets have no added parameters. Scaffold background #FFE655; Safe Area ON; root Column and widget expanded to fill available space; no native nav bar. Entry page HomePage. Preserve existing FlutterFlow-generated imports and settings; these are notes, not executable project configuration.
