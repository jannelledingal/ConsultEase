# ConsultEase
### Faculty–Student Consultation Scheduling and Management System

ConsultEase is an Android mobile application developed using **Flutter and Dart**, with **Firebase Authentication** and **Cloud Firestore** for user management and real-time data synchronization.

The system is designed to simplify academic consultation scheduling between faculty members and students. It provides separate role-based portals where faculty members can manage consultation schedules, set availability, and review student requests, while students can request consultations, monitor request statuses, and view their scheduled appointments.

#Sample UI views
# Sample UI Views

### Landing Page & Authentication
<p align="center">
  <img width="200" alt="Login Screen" src="https://github.com/user-attachments/assets/a4eba450-d369-4234-a249-7cc8f811d1be" />
</p>

---

### Faculty Views

| Dashboard | Manage Consultations | Student Requests | Faculty Availability |
| :---: | :---: | :---: | :---: |
| <img width="200" alt="Faculty Dashboard" src="https://github.com/user-attachments/assets/d5e401b0-a392-4d94-a62e-f4d915ae2fbb" /> | <img width="200" alt="Manage Consultations" src="https://github.com/user-attachments/assets/f628563b-7958-4c64-bf9b-408fffa22e9a" /> | <img width="200" alt="Student Requests" src="https://github.com/user-attachments/assets/d84ba788-7eb2-4472-ba6e-cedb362fda7b" /> | <img width="200" alt="Faculty Availability" src="https://github.com/user-attachments/assets/5f78f77f-ff68-4b68-8cca-bbc514491f36" /> |

---

### Student Views

| Dashboard | My Consultations | Request Modal | My Requests |
| :---: | :---: | :---: | :---: |
| <img width="200" alt="Student Dashboard" src="https://github.com/user-attachments/assets/5cdb7966-c8ab-4edb-8875-42a493324674" /> | <img width="200" alt="My Consultations" src="https://github.com/user-attachments/assets/da9ce687-d1b6-4d88-8d0d-ac46fb797e87" /> | <img width="200" alt="Request Consultation" src="https://github.com/user-attachments/assets/3e1383ab-568b-46a3-b21e-f84b9880d153" /> | <img width="200" alt="My Consultation Requests" src="https://github.com/user-attachments/assets/d6f072a6-7f0e-41d0-acef-033713210efb" /> |







## Features

### Authentication and User Management
- Student and Faculty account registration
- Email verification using Firebase Authentication
- Faculty authorization through a Firestore allowlist
- Automatic role-based login and navigation
- Persistent authenticated sessions
- Secure access through Firestore Security Rules

### Faculty Dashboard
- Overview of upcoming consultations
- Completed consultation statistics
- Pending student request counter
- Total consultation counter
- Upcoming consultation previews
- Weekly consultation activity chart
- Quick navigation to consultation management, student requests, and faculty availability

### Student Dashboard
- Upcoming consultation overview
- Completed consultation statistics
- Pending and approved request counters
- Upcoming consultation previews
- Access to consultation records and requests

### Consultation Management
- Create individual consultations
- Schedule group consultations for multiple students
- Select consultation type, date, time, and duration
- Add consultation titles and notes
- Edit and delete permitted consultation records
- Mark consultations as completed
- Display consultation statuses
- Search consultations by title or student name
- Filter by status, consultation type, and date
- Clear filters to restore the complete list
- Real-time consultation updates through Firestore

### Faculty Availability
- Configure available consultation days
- Set consultation start and end times
- Save and update weekly availability
- Validate schedules against configured availability
- Check for basic consultation scheduling conflicts

### Student Consultation Requests
- Browse registered Faculty accounts
- Select a Faculty member
- Enter consultation title, type, preferred schedule, duration, and reason
- Submit consultation requests
- Track pending, approved, declined, and cancelled requests
- Cancel pending requests

### Faculty Request Management
- View student consultation requests in real time
- Review student concerns and preferred schedules
- Approve or decline pending requests
- Display updated request statuses

**Current workflow:** Faculty approval updates the Student's request status. The Faculty member then creates the actual consultation appointment separately.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Android application development |
| Dart | Application logic and UI |
| Firebase Authentication | Registration, login, and email verification |
| Cloud Firestore | Consultation records, availability, requests, and user profiles |
| Firestore Security Rules | Role-based data access |
| Visual Studio Code | Development environment |
| Git and GitHub | Version control and source code management |

## Firebase Collections

| Collection | Description |
|---|---|
| `users` | Student and Faculty profiles |
| `faculty_allowlist` | Authorized Faculty registration emails |
| `faculty_availability` | Faculty weekly availability schedules |
| `consultations` | Individual and group consultation records |
| `consultation_requests` | Student-initiated consultation requests |

The project may also contain earlier development files and collections that are not part of the current active workflow.

## Consultation Types

- General
- Academic Advising
- Project Consultation
- Thesis Consultation
- Grade Consultation
- Other

## Application Workflow

### Faculty
1. Register using an authorized Faculty email.
2. Verify the email address and log in.
3. Configure consultation availability.
4. Create individual or group consultations.
5. Review and respond to Student consultation requests.
6. Manage consultation records and completed sessions.
7. Monitor consultation activity through dashboard summaries.

### Student
1. Register and verify an email address.
2. Log in to the Student Dashboard.
3. View assigned consultations.
4. Select a Faculty member and submit a consultation request.
5. Monitor the request status.
6. View scheduled consultations once created by Faculty.

## Project Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android SDK and an Android device or emulator
- Visual Studio Code or Android Studio
- Firebase project configured for the application

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/jannelledingal/ConsultEase.git
```

**2. Open the project**

```bash
cd ConsultEase
```

**3. Install dependencies**

```bash
flutter pub get
```

**4. Configure Firebase**

Ensure the project is connected to the intended Firebase project and has the required Firebase configuration for the target platform.

Enable Firebase Authentication, Cloud Firestore, and the appropriate Firestore Security Rules.

Faculty accounts must be authorized in the `faculty_allowlist` collection before registration.

**5. Connect an Android device**

Enable USB debugging and connect the device to the computer.

```bash
flutter devices
```

**6. Run the application**

```bash
flutter run
```

### Build Android APK

```bash
flutter build apk --debug
```

The generated APK is located at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## Testing and Validation

ConsultEase has undergone automated Flutter analysis, unit/widget testing, and Android debug APK build validation.

| Test | Result |
|---|---|
| `flutter analyze` | Passed — no issues found |
| `flutter test` | Passed — 20 tests |
| `flutter build apk --debug` | Successful |
| Android device testing | Conducted on a Xiaomi Android device |
| Live Firebase functionality | Manually checked during development |

The automated tests cover consultation models, request validation, role restrictions, status transitions, dashboard calculations, consultation filtering, and selected UI components.

The project includes testing and implementation reports for additional technical details.

## Current Limitations and Future Enhancements

The following functionality is proposed for future development:

- Faculty-initiated invitations requiring Student confirmation
- Individual response tracking for group invitations
- Student acceptance or rejection of Faculty invitations
- Alternative schedule proposals and rescheduling workflows
- Automatic creation of confirmed appointments after request approval
- In-app notification center for scheduling updates
- Searchable Faculty and Student directories
- Expanded consultation history and cancellation management

These features are part of the proposed system design but are not fully implemented in the current application.

## Firebase Plan

The current application is intended to operate using the **Firebase Spark (Free) plan**.

The active consultation workflows use Firebase Authentication and direct Cloud Firestore operations. Cloud Functions are not required for the implemented Student request and Faculty review workflow.

## Project Documentation

Additional project documents are available in the repository:

- `IMPLEMENTATION_REPORT.md`
- `TEST_REPORT.md`
- `DASHBOARD_UPGRADE_REPORT.md`
- `FIRESTORE_RULES_ADDITION.txt`

## Developer

**Jannelle Dingal**

## Project Status

**Functional prototype — tested and demonstrated**

ConsultEase currently supports role-based authentication, Faculty Availability, individual and group consultation scheduling, Student requests, Faculty approval and decline, consultation management, dashboard statistics, and consultation filtering.


