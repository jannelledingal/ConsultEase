# ConsultEase Test Report

Test date: 2026-12-15

## 1. Flutter Analyze Result

Command:

```text
flutter analyze
```

Result:

```text
No issues found!
```

An analysis error was found after extracting testable request helpers:

- `student` was nullable after the profile-role helper call.

The related code was corrected with an explicit null check. Analysis was then
rerun and passed.

## 2. Flutter Test Result

Command:

```text
flutter test
```

Result:

```text
All tests passed!
```

Nine tests passed:

- Existing Consultation model serialization test.
- Valid request field validation and trimming.
- Invalid request field validation.
- Student-only profile restriction.
- Faculty approval and decline transition rules.
- Student pending-request cancellation rules.
- Request status labels and colors.
- Red top validation banner.
- Role-specific portal navigation labels.

No live Firebase project was contacted by the test suite.

## 3. Android APK Build Result

Command:

```text
flutter build apk --debug
```

Result:

```text
√ Built build\app\outputs\flutter-apk\app-debug.apk
```

The build completed successfully. Gradle emitted non-fatal Java native-access
warnings for Gradle's native platform loader.

## 4. Available Devices

Command:

```text
flutter devices
```

Detected devices:

- Windows desktop
- Chrome web
- Edge web

No Android emulator or connected Android phone was detected.

## 5. Application Launch Result

Application launch was not performed because no Android device or emulator was
available.

No real account registration, login, or Firestore write was attempted.

## 6. Tests Passed

- `flutter analyze`
- `flutter test`
- Debug Android APK build
- Request field validation
- Student-only request profile restriction
- Faculty approval/decline transition checks
- Student cancellation checks
- Request status label and color checks
- Top red validation banner check
- Student/Faculty portal label check

## 7. Tests Failed

No test failures remained.

The first analysis run found one nullable-value error after testability helpers
were introduced. It was corrected and the analysis rerun passed.

## 8. Fixes Applied

The following minimal testability changes were made:

- Extracted pure request input validation from `ConsultationRequestService`.
- Added pure Student-profile, Faculty-decision, and Student-cancellation checks.
- Reused those helpers in the request service.
- Extracted request status label/color helpers for testability.
- Extracted the top red validation banner widget for testability.
- Added focused tests in `test/consultation_request_test.dart`.

No existing Consultation CRUD method, model, authentication flow, Firebase
configuration, or Faculty Availability method was changed.

## 9. Firebase Tests Requiring Manual Verification

The following Firebase checks could not be executed automatically:

- Live Firestore rule authorization.
- Student Faculty directory query with published rules.
- Student request query with published rules.
- Faculty request query with published rules.
- Request status update authorization.
- Original Consultation CRUD permissions.
- Faculty Availability permissions.

Reasons:

- No complete `firestore.rules` source exists in the workspace.
- `firebase.json` does not configure a Firestore rules file.
- Firebase CLI was not available.
- No Firestore emulator was available.
- No Android device was available for manual Firebase testing.

The local draft in `FIRESTORE_RULES_ADDITION.txt` was statically reviewed.
No rules were published.

## 10. Remaining Problems

- No Android emulator or connected Android phone was available for runtime
  launch.
- Live Firebase permission behavior remains unverified.
- Existing Consultation CRUD and Faculty Availability rules cannot be compared
  against a complete local rules source because that source is absent.
- No new composite Firestore index is required by the current request queries.

No live Firebase records were modified and no real consultation request was
created during testing.
