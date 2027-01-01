# Dutch local QA (not a release configuration)

Use a disposable local full-schema backend/DB, never a production service. Set the development .env API_BASE_URL explicitly (Android emulator: http://10.0.2.2:5000/api; host simulator: http://localhost:5000/api), then run:

```sh
flutter run --dart-define=MATHWORLD_QA_BUILD=true --dart-define=MATHWORLD_DUTCH_QA_ENABLED=true
```

Nederlands (QA) appears in Settings only with both flags and a local API. A saved NL locale is normalized to AR in non-QA builds. Use a synthetic learner; do not activate Dutch on the production backend. Against a real local backend, enable `DutchContent` there first: without it the backend answers an `nl` request in Arabic, its default language. The v037 minimal rehearsal database alone is not sufficient for a full student journey. Inline copy, track/journey labels, source approvals and end-to-end tests remain launch gates. EN fallback is not evidence that Dutch data is approved.

## Dutch student journey widgets

`test/dutch_student_journey_test.dart` pumps the daily challenge card, pagination, the topic card and the stages screen in Dutch. It pins the Dutch copy, the English fallback for API values without an approved Dutch translation, LTR layout, and that no Arabic text renders on the journey. The geometry workflow runs it with the other Dutch contract tests.
