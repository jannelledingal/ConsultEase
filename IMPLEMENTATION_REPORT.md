# ConsultEase Request Feature Implementation Report

## Files Created

- `lib/services/consultation_request_service.dart`
- `lib/screens/consultation_requests_screen.dart`
- `FIRESTORE_RULES_ADDITION.txt`
- `IMPLEMENTATION_REPORT.md`

## Files Modified

- `lib/screens/portal_screen.dart`
- `lib/screens/consultations_screen.dart`

The existing source backups were saved outside the repository at:

- `C:\Users\ADMIN\.copilot\session-state\c11a4599-4c1b-4c10-9c74-1ba9a9635622\files\consultease-backup\portal_screen.dart`
- `C:\Users\ADMIN\.copilot\session-state\c11a4599-4c1b-4c10-9c74-1ba9a9635622\files\consultease-backup\consultations_screen.dart`

## Existing Files Not Edited by This Task

- `lib/main.dart`
- `lib/models/consultation.dart`
- `lib/services/consultation_service.dart`
- `lib/services/auth_service.dart`
- `lib/screens/faculty_availability_screen.dart`
- `pubspec.yaml`
- Firebase project configuration

The worktree already contained pre-existing changes to some of these files.
Those existing changes were preserved.

## Features Implemented

### Consultation Request Service

- Uses the existing FirebaseAuth and FirebaseFirestore instances.
- Requires a verified authenticated account.
- Loads registered Faculty profiles for the Faculty directory.
- Verifies the authenticated student profile and selected Faculty profile.
- Creates documents only in `consultation_requests`.
- Sets new request status to `pending`.
- Stores the requested fields, including `preferredAt` as a Firestore Timestamp.
- Uses Firestore transactions for Faculty decisions and Student cancellation.
- Prevents cancellation after a request has been processed.
- Prevents a Student from approving or declining requests.
- Uses real-time Firestore streams for request lists.

### Consultation Request Screen

- Added a Student request form with:
  - Faculty selection
  - Title/topic
  - Consultation type
  - Preferred date/time
  - Duration
  - Reason
- Added validation and a red error banner.
- Added real-time Student request viewing.
- Added real-time Faculty request viewing.
- Added pending request cancellation for Students.
- Added approve/decline actions for Faculty.
- Displayed status labels.
- Kept approved requests separate from confirmed consultations.

### Portal Navigation

- Added `Request Consultation` for Students.
- Added `Student Requests` for Faculty.
- Both navigation items open `ConsultationRequestsScreen(role: role)`.
- Existing consultation, availability, logout, and dashboard actions remain.

### Dashboard Styling

- Applied the requested light background.
- Applied the requested primary teal color.
- Applied light card backgrounds and rounded corners.
- Preserved the existing dashboard structure.

### Existing Consultation Form

- Added `buildTopErrorBanner`.
- Positioned the red error banner below the dialog heading and above the
  scrollable form.
- Reused the existing `_error` state.
- Added the top summary text for form validation failures.
- Removed the duplicate error at the bottom of the form.
- Preserved existing fields, save methods, CRUD logic, conflict checks,
  availability checks, group logic, and scheduling restrictions.

## Verification

### Flutter Analysis

Command run:

```text
flutter analyze
```

Result:

```text
No issues found!
```

The source was formatted before analysis.

### Runtime Tests

No runtime or emulator tests were performed. The application was not run
against live Firebase data.

### Collection and Function Check

- The new request service writes only to `consultation_requests`.
- It does not write to `consultations`.
- It does not call Cloud Functions.
- It does not enable billing or deploy Firebase resources.

## Firestore Security Rules Requiring Manual Review

`FIRESTORE_RULES_ADDITION.txt` contains:

- The exact `consultation_requests` rules block supplied for this task.
- The proposed `/users` `allow get` and `allow list` patch.

No Firestore rules were published.

The current workspace does not contain a complete `firestore.rules` file.
The draft must be manually merged into the complete deployed rules file.

The request block assumes that the existing rules already define:

- `verified()`
- `faculty()`

The proposed `/users` patch exposes only existing Faculty profile fields to
verified users. Do not add private fields to existing user profiles.

## Firestore Indexes

No new composite Firestore index is required by the supplied queries:

- Faculty directory query: `role == 'faculty'` with `limit(100)`.
- Request query: one equality field (`studentId` or `facultyId`).
- No `orderBy` is used in these queries.

The screen performs local sorting of the returned request documents.

## Manual Student Testing

1. Sign in with a verified Student account.
2. Open `Request Consultation` from the Student portal.
3. Confirm that Faculty names load in the Faculty dropdown.
4. Submit an empty form and confirm the red top banner appears.
5. Submit with a past date/time and confirm future-schedule validation.
6. Submit valid details and confirm the dialog closes.
7. Open `My Consultation Requests`.
8. Confirm the new request appears with `PENDING` status.
9. Cancel the pending request and confirm status becomes `CANCELLED`.
10. Confirm no new record appears in the existing `consultations` collection.

## Manual Faculty Testing

1. Sign in with a verified Faculty account.
2. Open `Student Requests` from the Faculty portal.
3. Confirm requests assigned to the current Faculty appear.
4. Approve one pending request and confirm status becomes `APPROVED`.
5. Decline another pending request and confirm status becomes `DECLINED`.
6. Confirm Faculty cannot cancel a request.
7. Confirm the Faculty still has to create an actual consultation separately.

## Security Testing

After manually publishing the reviewed rules:

- Confirm a Student cannot list another Student's request.
- Confirm a Faculty can list only requests assigned to that Faculty.
- Confirm a Student cannot approve or decline requests.
- Confirm a Faculty cannot modify a request assigned to another Faculty.
- Confirm delete operations remain denied.
- Confirm verified Students can read the Faculty directory.
- Confirm the directory query remains limited to 100 records.

## Unresolved Items

- None in Dart compilation or `flutter analyze`.
- Live Firebase behavior and rule behavior require manual testing.
- The complete deployed Firestore rules were not available in the workspace,
  so the draft could not be merged or published.
