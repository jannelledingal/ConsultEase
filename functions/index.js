
const { onCall, HttpsError } =
  require("firebase-functions/v2/https");

const { initializeApp } =
  require("firebase-admin/app");

const {
  getFirestore,
  Timestamp,
  FieldValue,
} = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

const REGION = "asia-southeast1";
const TIME_ZONE = "Asia/Manila";

const TYPES = [
  "General",
  "Academic Advising",
  "Project Consultation",
  "Thesis Consultation",
  "Grade Consultation",
  "Other",
];

const MAX_STUDENTS = 5;
const DAY_MS = 24 * 60 * 60 * 1000;

// ============================================================
// VALIDATION HELPERS
// ============================================================

function fail(message, code = "invalid-argument") {
  throw new HttpsError(code, message);
}

function requireFacultyAuth(request) {
  if (
    !request.auth ||
    request.auth.token.email_verified !== true
  ) {
    fail(
      "Please sign in with a verified Faculty account.",
      "unauthenticated"
    );
  }

  return request.auth.uid;
}

function validateBookingId(bookingId) {
  if (
    typeof bookingId !== "string" ||
    !/^[A-Za-z0-9]{1,128}$/.test(bookingId)
  ) {
    fail("A valid booking ID is required.");
  }
}

function validateDetails(input) {
  const title =
    typeof input.title === "string"
      ? input.title.trim()
      : "";

  const notes =
    typeof input.notes === "string"
      ? input.notes.trim()
      : "";

  const consultationType = input.consultationType;
  const durationMinutes = input.durationMinutes;
  const startMs = input.startMs;

  if (title.length < 3 || title.length > 100) {
    fail("Title must contain 3 to 100 characters.");
  }

  if (notes.length > 500) {
    fail("Notes cannot exceed 500 characters.");
  }

  if (!TYPES.includes(consultationType)) {
    fail("Please select a valid consultation type.");
  }

  if (![30, 45, 60].includes(durationMinutes)) {
    fail("Duration must be 30, 45, or 60 minutes.");
  }

  if (!Number.isSafeInteger(startMs) || startMs <= 0) {
    fail("Invalid consultation date and time.");
  }

  return {
    title,
    notes,
    consultationType,
    durationMinutes,
    startMs,
    endMs: startMs + durationMinutes * 60000,
  };
}

function validateFutureSchedule(startMs) {
  const now = Date.now();

  if (
    startMs <= now ||
    startMs > now + 2 * 365 * DAY_MS
  ) {
    fail("Choose a future schedule within two years.");
  }
}

function validateStudents(studentIds) {
  if (
    !Array.isArray(studentIds) ||
    studentIds.length < 1 ||
    studentIds.length > MAX_STUDENTS ||
    !studentIds.every(
      (id) =>
        typeof id === "string" &&
        /^[A-Za-z0-9]{1,128}$/.test(id)
    ) ||
    new Set(studentIds).size !== studentIds.length
  ) {
    fail("Select between 1 and 5 unique students.");
  }
}

// ============================================================
// MANILA DATE AND TIME HELPERS
// ============================================================

function manilaDateParts(milliseconds) {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: TIME_ZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(new Date(milliseconds));

  const result = {};

  for (const part of parts) {
    if (part.type !== "literal") {
      result[part.type] = Number(part.value);
    }
  }

  return result;
}

function getLocalSchedule(milliseconds) {
  const parts = manilaDateParts(milliseconds);

  const dateKey = [
    parts.year,
    String(parts.month).padStart(2, "0"),
    String(parts.day).padStart(2, "0"),
  ].join("");

  const dayOfWeek = new Date(
    Date.UTC(
      parts.year,
      parts.month - 1,
      parts.day
    )
  ).getUTCDay();

  return {
    dateKey,
    weekday: dayOfWeek === 0 ? 7 : dayOfWeek,
    startMinutes: parts.hour * 60 + parts.minute,
  };
}

function validateLocalSchedule(startMs, endMs) {
  const local = getLocalSchedule(startMs);

  if (local.startMinutes % 15 !== 0) {
    fail("Choose a time on a 15-minute interval.");
  }

  const endLocal = getLocalSchedule(endMs - 1);

  if (endLocal.dateKey !== local.dateKey) {
    fail("A consultation cannot cross midnight.");
  }

  return local;
}

function overlaps(aStart, aEnd, bStart, bEnd) {
  return aStart < bEnd && bStart < aEnd;
}

// ============================================================
// FIRESTORE HELPERS
// ============================================================

function facultyReference(facultyId) {
  return db.collection("users").doc(facultyId);
}

function availabilityReference(facultyId) {
  return db
    .collection("faculty_availability")
    .doc(facultyId);
}

function dayReference(facultyId, dateKey) {
  return db
    .collection("faculty_booking_days")
    .doc(`${facultyId}_${dateKey}`);
}

function bookingReference(bookingId) {
  return db
    .collection("consultation_bookings")
    .doc(bookingId);
}

function consultationReference(id) {
  return db.collection("consultations").doc(id);
}

function validateFacultyProfile(snapshot) {
  if (
    !snapshot.exists ||
    snapshot.data().role !== "faculty"
  ) {
    fail(
      "Only registered Faculty accounts may manage bookings.",
      "permission-denied"
    );
  }
}

function validateAvailability(
  snapshot,
  local,
  durationMinutes
) {
  if (!snapshot.exists) {
    fail(
      "Please set Faculty Availability first.",
      "failed-precondition"
    );
  }

  const availability = snapshot.data();

  if (
    !Array.isArray(availability.weekdays) ||
    !availability.weekdays.includes(local.weekday) ||
    !Number.isInteger(availability.startMinutes) ||
    !Number.isInteger(availability.endMinutes) ||
    local.startMinutes < availability.startMinutes ||
    local.startMinutes + durationMinutes >
      availability.endMinutes
  ) {
    fail(
      "The selected schedule is outside Faculty Availability.",
      "failed-precondition"
    );
  }
}

function getReservations(snapshot) {
  if (!snapshot.exists) {
    return {};
  }

  const reservations = snapshot.data().reservations;

  if (
    reservations === undefined ||
    reservations === null
  ) {
    return {};
  }

  if (
    typeof reservations !== "object" ||
    Array.isArray(reservations)
  ) {
    fail(
      "Reservation data is invalid.",
      "failed-precondition"
    );
  }

  return { ...reservations };
}

function checkReservations(
  reservations,
  startMs,
  endMs,
  ignoredBookingId = ""
) {
  for (const [id, reservation] of Object.entries(
    reservations
  )) {
    if (id === ignoredBookingId) {
      continue;
    }

    if (
      !Number.isSafeInteger(reservation.startMs) ||
      !Number.isSafeInteger(reservation.endMs)
    ) {
      fail(
        "Existing reservation data is invalid.",
        "failed-precondition"
      );
    }

    if (
      overlaps(
        startMs,
        endMs,
        reservation.startMs,
        reservation.endMs
      )
    ) {
      fail(
        "Another consultation already occupies this time.",
        "already-exists"
      );
    }
  }
}

function checkExistingConsultations(
  snapshot,
  startMs,
  endMs,
  ignoredBookingId = ""
) {
  for (const document of snapshot.docs) {
    const data = document.data();

    if (data.status !== "confirmed") {
      continue;
    }

    if (
      ignoredBookingId &&
      data.bookingId === ignoredBookingId
    ) {
      continue;
    }

    if (
      !(data.scheduledAt instanceof Timestamp) ||
      !Number.isInteger(data.durationMinutes)
    ) {
      fail(
        "An existing consultation has invalid schedule data.",
        "failed-precondition"
      );
    }

    const oldStart = data.scheduledAt.toMillis();
    const oldEnd =
      oldStart + data.durationMinutes * 60000;

    if (overlaps(startMs, endMs, oldStart, oldEnd)) {
      fail(
        "The selected schedule conflicts with an existing consultation.",
        "already-exists"
      );
    }
  }
}

function facultyConsultationsQuery(facultyId) {
  return db
    .collection("consultations")
    .where("facultyId", "==", facultyId);
}

async function readParticipants(
  transaction,
  bookingSnapshot
) {
  const booking = bookingSnapshot.data();

  const ids = booking.consultationIds;
  const studentIds = booking.studentIds;

  if (
    !Array.isArray(ids) ||
    !Array.isArray(studentIds) ||
    ids.length < 1 ||
    ids.length > MAX_STUDENTS ||
    ids.length !== studentIds.length ||
    new Set(ids).size !== ids.length ||
    !ids.every(
      (id) =>
        typeof id === "string" &&
        /^[A-Za-z0-9]{1,128}$/.test(id)
    )
  ) {
    fail(
      "Booking participant information is invalid.",
      "failed-precondition"
    );
  }

  const participants = [];

  for (const id of ids) {
    participants.push(
      await transaction.get(consultationReference(id))
    );
  }

  for (let i = 0; i < participants.length; i++) {
    const snapshot = participants[i];

    if (!snapshot.exists) {
      fail(
        "A consultation record is missing.",
        "failed-precondition"
      );
    }

    const data = snapshot.data();

    if (
      data.bookingId !== bookingSnapshot.id ||
      data.facultyId !== booking.facultyId ||
      data.studentId !== studentIds[i]
    ) {
      fail(
        "Consultation records do not match the booking.",
        "failed-precondition"
      );
    }
  }

  return participants;
}

// ============================================================
// 1. CREATE CONSULTATION BOOKING
// ============================================================

exports.createConsultationBooking = onCall(
  {
    region: REGION,
    maxInstances: 10,
  },
  async (request) => {
    const facultyId = requireFacultyAuth(request);
    const input = request.data || {};

    const details = validateDetails(input);

    validateFutureSchedule(details.startMs);
    validateStudents(input.studentIds);

    const local = validateLocalSchedule(
      details.startMs,
      details.endMs
    );

    const facultyRef = facultyReference(facultyId);

    const availabilityRef =
      availabilityReference(facultyId);

    const dayRef = dayReference(
      facultyId,
      local.dateKey
    );

    const bookingRef =
      db.collection("consultation_bookings").doc();

    const consultationRefs = input.studentIds.map(
      () => db.collection("consultations").doc()
    );

    const studentRefs = input.studentIds.map(
      (id) => db.collection("users").doc(id)
    );

    return db.runTransaction(async (transaction) => {
      // READ ALL DOCUMENTS BEFORE WRITING

      const facultySnap =
        await transaction.get(facultyRef);

      const availabilitySnap =
        await transaction.get(availabilityRef);

      const daySnap =
        await transaction.get(dayRef);

      const studentSnapshots = [];

      for (const ref of studentRefs) {
        studentSnapshots.push(
          await transaction.get(ref)
        );
      }

      const existingSnap = await transaction.get(
        facultyConsultationsQuery(facultyId)
      );

      // VALIDATE FACULTY AND AVAILABILITY

      validateFacultyProfile(facultySnap);

      validateAvailability(
        availabilitySnap,
        local,
        details.durationMinutes
      );

      // VALIDATE SELECTED STUDENTS

      const names = [];

      for (const snapshot of studentSnapshots) {
        if (
          !snapshot.exists ||
          snapshot.data().role !== "student"
        ) {
          fail(
            "One selected student is not registered.",
            "failed-precondition"
          );
        }

        const name = snapshot.data().name;

        if (
          typeof name !== "string" ||
          name.trim().length === 0
        ) {
          fail(
            "A selected student profile is incomplete.",
            "failed-precondition"
          );
        }

        names.push(name.trim());
      }

      // CHECK RESERVATION CONFLICTS

      const reservations = getReservations(daySnap);

      checkReservations(
        reservations,
        details.startMs,
        details.endMs
      );

      // ALSO CHECK OLDER CONSULTATION RECORDS

      checkExistingConsultations(
        existingSnap,
        details.startMs,
        details.endMs
      );

      // RESERVE THE SELECTED TIME

      reservations[bookingRef.id] = {
        startMs: details.startMs,
        endMs: details.endMs,
      };

      transaction.set(dayRef, {
        facultyId,
        dateKey: local.dateKey,
        reservations,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // CREATE THE MAIN BOOKING

      transaction.create(bookingRef, {
        facultyId,
        studentIds: input.studentIds,
        consultationIds: consultationRefs.map(
          (ref) => ref.id
        ),
        startMs: details.startMs,
        endMs: details.endMs,
        dateKey: local.dateKey,
        status: "confirmed",
        createdAt: FieldValue.serverTimestamp(),
      });

      // CREATE ONE CONSULTATION PER STUDENT

      for (let i = 0; i < studentRefs.length; i++) {
        transaction.create(consultationRefs[i], {
          title: details.title,
          facultyId,
          studentId: input.studentIds[i],
          studentName: names[i],
          scheduledAt: Timestamp.fromMillis(
            details.startMs
          ),
          durationMinutes: details.durationMinutes,
          notes: details.notes,
          status: "confirmed",
          consultationType: details.consultationType,
          groupId:
            input.studentIds.length > 1
              ? bookingRef.id
              : "",
          bookingId: bookingRef.id,
          createdAt: FieldValue.serverTimestamp(),
        });
      }

      return {
        success: true,
        bookingId: bookingRef.id,
        numberOfStudents: input.studentIds.length,
      };
    });
  }
);

// ============================================================
// 2. UPDATE OR COMPLETE CONSULTATION BOOKING
// ============================================================

exports.updateConsultationBooking = onCall(
  {
    region: REGION,
    maxInstances: 10,
  },
  async (request) => {
    const facultyId = requireFacultyAuth(request);
    const input = request.data || {};

    validateBookingId(input.bookingId);

    const details = validateDetails(input);

    if (
      !["confirmed", "completed"].includes(input.status)
    ) {
      fail("Invalid consultation status.");
    }

    const newStatus = input.status;

    const local = validateLocalSchedule(
      details.startMs,
      details.endMs
    );

    if (newStatus === "confirmed") {
      validateFutureSchedule(details.startMs);
    }

    const bookingRef =
      bookingReference(input.bookingId);

    const facultyRef =
      facultyReference(facultyId);

    const availabilityRef =
      availabilityReference(facultyId);

    return db.runTransaction(async (transaction) => {
      // READ THE CURRENT BOOKING

      const bookingSnap =
        await transaction.get(bookingRef);

      if (!bookingSnap.exists) {
        fail("Booking was not found.", "not-found");
      }

      const booking = bookingSnap.data();

      if (booking.facultyId !== facultyId) {
        fail(
          "You cannot edit another Faculty member's booking.",
          "permission-denied"
        );
      }

      if (booking.status !== "confirmed") {
        fail(
          "Only confirmed bookings can be edited.",
          "failed-precondition"
        );
      }

      const oldStartMs = booking.startMs;
      const oldEndMs = booking.endMs;

      const oldDuration =
        (oldEndMs - oldStartMs) / 60000;

      // When completing, preserve the original schedule.
      // Completing a meeting also requires its end time
      // to have passed.

      if (newStatus === "completed") {
        if (oldEndMs > Date.now()) {
          fail(
            "The consultation has not ended yet.",
            "failed-precondition"
          );
        }

        if (
          details.startMs !== oldStartMs ||
          details.durationMinutes !== oldDuration
        ) {
          fail(
            "You cannot change the schedule while marking it completed.",
            "failed-precondition"
          );
        }
      }

      const sameDay =
        booking.dateKey === local.dateKey;

      const oldDayRef = dayReference(
        facultyId,
        booking.dateKey
      );

      const newDayRef = dayReference(
        facultyId,
        local.dateKey
      );

      // ALL READS BEFORE WRITES

      const facultySnap =
        await transaction.get(facultyRef);

      const availabilitySnap =
        await transaction.get(availabilityRef);

      const oldDaySnap =
        await transaction.get(oldDayRef);

      const newDaySnap = sameDay
        ? oldDaySnap
        : await transaction.get(newDayRef);

      const participants =
        await readParticipants(
          transaction,
          bookingSnap
        );

      const existingSnap = await transaction.get(
        facultyConsultationsQuery(facultyId)
      );

      validateFacultyProfile(facultySnap);

      if (!oldDaySnap.exists) {
        fail(
          "The previous reservation day is missing.",
          "failed-precondition"
        );
      }

      const oldReservations =
        getReservations(oldDaySnap);

      if (!oldReservations[input.bookingId]) {
        fail(
          "The existing reservation could not be found.",
          "failed-precondition"
        );
      }

      if (newStatus === "confirmed") {
        validateAvailability(
          availabilitySnap,
          local,
          details.durationMinutes
        );

        const targetReservations = sameDay
          ? oldReservations
          : getReservations(newDaySnap);

        checkReservations(
          targetReservations,
          details.startMs,
          details.endMs,
          input.bookingId
        );

        checkExistingConsultations(
          existingSnap,
          details.startMs,
          details.endMs,
          input.bookingId
        );
      }

      // UPDATE THE RESERVATION

      delete oldReservations[input.bookingId];

      if (
        sameDay &&
        newStatus === "confirmed"
      ) {
        oldReservations[input.bookingId] = {
          startMs: details.startMs,
          endMs: details.endMs,
        };
      }

      // One write to the previous day document.

      transaction.update(oldDayRef, {
        reservations: oldReservations,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // Reserve the new day only if the booking moves.

      if (
        !sameDay &&
        newStatus === "confirmed"
      ) {
        const newReservations =
          getReservations(newDaySnap);

        newReservations[input.bookingId] = {
          startMs: details.startMs,
          endMs: details.endMs,
        };

        transaction.set(newDayRef, {
          facultyId,
          dateKey: local.dateKey,
          reservations: newReservations,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      // UPDATE THE MASTER BOOKING

      transaction.update(bookingRef, {
        startMs: details.startMs,
        endMs: details.endMs,
        dateKey: local.dateKey,
        status: newStatus,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // UPDATE EVERY ASSIGNED STUDENT RECORD

      for (const participant of participants) {
        transaction.update(participant.ref, {
          title: details.title,
          scheduledAt: Timestamp.fromMillis(
            details.startMs
          ),
          durationMinutes: details.durationMinutes,
          notes: details.notes,
          consultationType: details.consultationType,
          status: newStatus,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      return {
        success: true,
        bookingId: input.bookingId,
        status: newStatus,
        updatedStudents: participants.length,
      };
    });
  }
);

// ============================================================
// 3. DELETE CONSULTATION BOOKING
// ============================================================

exports.deleteConsultationBooking = onCall(
  {
    region: REGION,
    maxInstances: 10,
  },
  async (request) => {
    const facultyId = requireFacultyAuth(request);
    const input = request.data || {};

    validateBookingId(input.bookingId);

    const bookingRef =
      bookingReference(input.bookingId);

    const facultyRef =
      facultyReference(facultyId);

    return db.runTransaction(async (transaction) => {
      const bookingSnap =
        await transaction.get(bookingRef);

      if (!bookingSnap.exists) {
        fail("Booking was not found.", "not-found");
      }

      const booking = bookingSnap.data();

      if (booking.facultyId !== facultyId) {
        fail(
          "You cannot delete another Faculty member's booking.",
          "permission-denied"
        );
      }

      const dayRef = dayReference(
        facultyId,
        booking.dateKey
      );

      // READ EVERYTHING BEFORE WRITING

      const facultySnap =
        await transaction.get(facultyRef);

      const daySnap =
        await transaction.get(dayRef);

      const participants =
        await readParticipants(
          transaction,
          bookingSnap
        );

      validateFacultyProfile(facultySnap);

      // RELEASE THE RESERVED TIME IF STILL CONFIRMED

      if (booking.status === "confirmed") {
        if (!daySnap.exists) {
          fail(
            "The reservation day was not found.",
            "failed-precondition"
          );
        }

        const reservations =
          getReservations(daySnap);

        if (!reservations[input.bookingId]) {
          fail(
            "The booking reservation is missing.",
            "failed-precondition"
          );
        }

        delete reservations[input.bookingId];

        transaction.update(dayRef, {
          reservations,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      // DELETE ALL STUDENT CONSULTATION RECORDS

      for (const participant of participants) {
        transaction.delete(participant.ref);
      }

      // DELETE THE MASTER BOOKING

      transaction.delete(bookingRef);

      return {
        success: true,
        bookingId: input.bookingId,
        deletedStudents: participants.length,
      };
    });
  }
);
