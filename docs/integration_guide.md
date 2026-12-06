# Functionality integration

- Preserve tested UI and navigation. Coordinate with the group before replacing widgets or generated code.
- Manual form: _saveTransaction validates name and positive amount, builds a map with name, amount, type (Jualan/Modal), payment (Tunai/QR), date. Replace debug-only logic with real validated persistence; avoid duplicate writes. Do not show success on failure.
- Voice form: replace startDemo and sample transcript with actual permission-aware speech recognition and transaction parsing. Review/edit all records before save. Preserve missing-name and amount validation. Add timestamp and persistent identifiers; save batch reliably. Cancel must not write data.
- FinancialCard: replace static RM0.00 with today's shared transaction totals. Net = sales minus costs/modal according to group scope.
- HistoryScreen and ReportScreen: replace independent sample datasets with the same persisted transactions; reflect edits, deletions, dates, daily/weekly/monthly report and PDF generation. Handle empty/loading/error states.
- SettingsScreen: connect font size and other supported accessibility settings to global state; verify layout and contrast across screens.
- Notification: only signal after confirmed save. Replace demo subtitle with accurate success detail once persistence works. Handle persistence errors visibly; do not claim saved if it was not.
- Never commit private credentials, access tokens, customer records or real business data.
