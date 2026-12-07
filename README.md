# ConsultEase
### Faculty–Student Consultation Scheduling and Management System

ConsultEase is an Android mobile application developed using **Flutter and Dart**, with **Firebase Authentication** and **Cloud Firestore** for user management and data storage.

The application aims to improve how faculty members and students organize, schedule, and monitor academic consultations. It provides separate portals for faculty members and students, allowing authorized users to manage consultation records through a simple and accessible interface.

ConsultEase is developed as an academic project for **IT Professional Track 5** at the **University of Mindanao**.

---

## Project Objectives

The main objective of ConsultEase is to develop a mobile application that simplifies academic consultation scheduling and management.

Specifically, the project aims to:

1. Provide secure account registration, authentication, and email verification.
2. Automatically direct faculty members and students to their respective portals.
3. Allow faculty members to create, view, update, and delete consultation appointments.
4. Allow students to view their assigned consultations.
5. Maintain consultation records using Firebase Cloud Firestore.
6. Develop an organized, user-friendly interface for Android devices.
7. Expand the system to support consultation requests, scheduling, and appointment tracking.

---

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Application programming language |
| Firebase Authentication | Account management and email verification |
| Cloud Firestore | Cloud database and consultation records |
| Firebase Security Rules | Role-based database access |
| Visual Studio Code | Development environment |
| Android SDK | Android application building and testing |
| Git and GitHub | Version control and source code management |

---

## Implemented Features

### 1. User Authentication
- Account registration and login
- Email verification
- Password reset
- Persistent authentication sessions
- Automatic role-based navigation

### 2. Faculty Portal
- Dedicated faculty dashboard
- View consultation records
- Create consultation appointments
- Edit consultation information
- Delete consultation records
- Mark consultations as completed
- Select registered students when scheduling appointments

### 3. Student Portal
- Dedicated student dashboard
- View assigned consultations
- Access consultation details
- Role-restricted consultation access

### 4. Consultation Management (CRUD)

ConsultEase supports the four fundamental database operations:

| Operation | Description |
|---|---|
| Create | Faculty members create consultation appointments |
| Read | Authorized users view consultation details |
| Update | Faculty members modify existing consultation records |
| Delete | Faculty members remove consultation appointments |

Consultation records are stored in Cloud Firestore.

### 5. Role-Based Access Control
- Faculty and Student roles
- Faculty account approval through a Firestore allowlist
- Automatic identification of user roles
- Firestore Security Rules to restrict unauthorized access

---

## Planned Features

The following features are included in the proposed system design and are intended for future development:

- Faculty availability management
- Student-initiated consultation requests
- Faculty approval and rejection of requests
- Consultation invitations and student responses
- Consultation rescheduling
- Multiple-student scheduling
- Searchable Faculty and Student directories
- Advanced dashboard statistics and charts
- Appointment status filters
- In-app notifications and consultation updates
- Schedule conflict detection

These features are not yet part of the completed prototype.

---

## System Workflow

### Faculty Workflow

1. Register or log in using an authorized Faculty account.
2. Complete email verification.
3. Access the Faculty Dashboard.
4. Open Consultation Management.
5. Select a registered student.
6. Enter the consultation title, schedule, duration, and notes.
7. Save the appointment to Cloud Firestore.
8. View, update, complete, or delete consultation records as needed.

### Student Workflow

1. Register as a Student.
2. Verify the registered email address.
3. Log in to ConsultEase.
4. Access the Student Dashboard.
5. View consultation appointments assigned by faculty members.

---

## Project Structure

```text
consultease/
├── android/
├── ios/
├── lib/
│   ├── models/
│   │   └── consultation.dart
│   ├── screens/
│   │   ├── auth_screen.dart
│   │   ├── consultations_screen.dart
│   │   └── portal_screen.dart
│   ├── services/
│   │   ├── auth_service.dart
│   │   └── consultation_service.dart
│   ├── firebase_options.dart
│   └── main.dart
├── test/
│   └── widget_test.dart
├── pubspec.yaml
└── README.md
```

---

## Installation and Setup

### Prerequisites

Install the following tools:

- Flutter SDK
- Dart SDK
- Visual Studio Code or Android Studio
- Android SDK
- Git
- Firebase CLI and FlutterFire CLI for Firebase configuration

### 1. Clone the Repository

```bash
git clone https://github.com/jannelledingal/ConsultEase.git
cd ConsultEase
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

ConsultEase requires a Firebase project with:

- Firebase Authentication enabled for Email/Password
- Cloud Firestore configured
- Appropriate Firestore Security Rules
- Authorized Faculty accounts and allowlist entries

Use FlutterFire CLI to configure the application with your own Firebase project:

```bash
flutterfire configure
```

The Firebase configuration must match the Android application identifier.

### 4. Connect an Android Device

Enable Developer Options and USB Debugging on your Android device.

Check connected devices:

```bash
flutter devices
```

### 5. Run the Application

```bash
flutter run
```

To select a specific device:

```bash
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the identifier shown by `flutter devices`.

---

## Testing and Validation

The current prototype has been tested on an Android smartphone running Xiaomi HyperOS.

The following operations were successfully tested:

- Faculty account login
- Student account login
- Automatic role-based portal navigation
- Consultation creation
- Consultation record retrieval
- Consultation editing
- Consultation deletion
- Student viewing of assigned consultations
- Cloud Firestore data synchronization

The project also passed the Flutter analysis and unit tests during initial development.

---

## Current Development Status

**Functional prototype — Core CRUD implemented and tested**

The application currently supports basic authentication, Faculty and Student portals, and consultation management.

Additional features remain under development and are subject to further academic review and project requirements.

---

## Developer

**Jannelle Jean Dingal**

University of Mindanao  
IT Professional Track 5  
Academic Year 2026–2027

**GitHub:** https://github.com/jannelledingal

---

## Project Purpose

ConsultEase is developed for educational and academic purposes as part of a course project.

The application demonstrates Flutter mobile development, Firebase integration, user authentication, role-based access control, and cloud-based CRUD operations.

---

*ConsultEase — Making academic consultations easier to organize and manage.*
