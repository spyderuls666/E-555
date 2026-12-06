# App State

| Name | Type | Is List | Persisted | Default |
|---|---|---|---|---|
| hasSeenOnboarding | Boolean | false | true | false |
| showTransactionSuccess | Boolean | false | false | false |

HomePage On Page Load: condition `hasSeenOnboarding`. TRUE: no action. FALSE: Navigate To PanduanPage, Allow Back Navigation OFF, Default transition. UserGuideScreen writes hasSeenOnboarding=true before navigation on either Mula Sekarang or Langkau.

HomePage reads showTransactionSuccess after the first frame, clears it, shows the demo notification above nav for six seconds or until X is pressed. Both transaction forms set this flag when demo validation succeeds. For real use, set only after confirmed persistence. No sensitive data is stored by these flags.
