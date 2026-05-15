// Firebase Config
const firebaseConfig = {
  apiKey: "AIzaSyAipxzixRvKGd1I6Xs31L0VPDBEFWbVcho",
  authDomain: "caregiver-45467.firebaseapp.com",
  projectId: "caregiver-45467",
  storageBucket: "caregiver-45467.appspot.com",
  messagingSenderId: "279735235140",
  appId: "1:279732525140:web:f909f2e81c109871db35c1"
};

// Init Firebase
firebase.initializeApp(firebaseConfig);
const db = firebase.firestore();

// DOM
const patientsEl = document.getElementById("patients");
const activeEl = document.getElementById("active");
const criticalEl = document.getElementById("critical");
const todayEl = document.getElementById("today");
const patientListEl = document.getElementById("patientList");
const patientDetailAreaEl = document.getElementById("patientDetailArea");
const patientPanelTitleEl = document.getElementById("patientPanelTitle");
const allPatientsCardEl = document.getElementById("allPatientsCard");
const criticalCardEl = document.getElementById("criticalCard");
const appointmentsCardEl = document.getElementById("appointmentsCard");
const dashboardMessagesEl = document.getElementById("dashboardMessages");
const seenRoomsKey = "doctorSeenChatRooms";

let patients = [];
let appointments = [];
let currentView = "all";
let selectedPatientId = "";

function isLevelThreePatient(data) {
  const level = data.level || "";
  return level === 3 || level === "3" || level === "High (Level 3)";
}

function formatValue(value) {
  if (value === undefined || value === null || value === "") {
    return "-";
  }

  if (value && typeof value.toDate === "function") {
    return value.toDate().toLocaleString();
  }

  if (Array.isArray(value)) {
    return value.length ? value.join(", ") : "-";
  }

  if (typeof value === "object") {
    return JSON.stringify(value);
  }

  return String(value);
}

function toDate(value) {
  if (!value) {
    return null;
  }

  if (typeof value.toDate === "function") {
    return value.toDate();
  }

  const parsedDate = new Date(value);
  return Number.isNaN(parsedDate.getTime()) ? null : parsedDate;
}

function getSeenRooms() {
  try {
    return JSON.parse(localStorage.getItem(seenRoomsKey)) || {};
  } catch (error) {
    return {};
  }
}

function isUnreadDashboardMessage(roomId, data) {
  if (data.role !== "patient") {
    return false;
  }

  const messageDate = toDate(data.time);
  if (!messageDate) {
    return true;
  }

  const seenAt = getSeenRooms()[roomId] || 0;
  return messageDate.getTime() > seenAt;
}

function getFirstValue(data, fields) {
  for (const field of fields) {
    if (data[field] !== undefined && data[field] !== null && data[field] !== "") {
      return data[field];
    }
  }

  return "";
}

function getAppointmentSortTime(appointment) {
  const data = appointment.data;
  const date = toDate(getFirstValue(data, ["createdAt", "bookedAt", "timestamp", "appointmentDate", "date"]));
  return date ? date.getTime() : 0;
}

function getRecordSortTime(record) {
  const data = record.data;
  const date = toDate(getFirstValue(data, ["createdAt", "updatedAt", "date", "day", "time", "timestamp"]));
  return date ? date.getTime() : 0;
}

function getRecordDateLabel(record, fallbackIndex) {
  const date = toDate(getFirstValue(record.data, ["date", "day", "createdAt", "updatedAt", "time", "timestamp"]));

  if (!date) {
    return `#${fallbackIndex + 1}`;
  }

  return date.toLocaleDateString([], {
    month: "short",
    day: "numeric"
  });
}

function clearElement(element) {
  element.innerHTML = "";
}

function createEmptyState(text) {
  const empty = document.createElement("div");
  empty.className = "empty-state";
  empty.textContent = text;
  return empty;
}

function createPatientCard(patient) {
  const data = patient.data;
  const card = document.createElement("div");
  card.className = isLevelThreePatient(data) ? "patient-card level-three-detail" : "patient-card";
  card.setAttribute("role", "button");
  card.setAttribute("tabindex", "0");

  const title = document.createElement("h4");
  title.className = "patient-name-button";
  title.textContent = data.name || "Unknown Patient";
  card.appendChild(title);

  const details = document.createElement("div");
  details.className = "patient-details";

  const fieldsToShow = [
    { label: "Age", value: data.age },
    { label: "Autism Level", value: getFirstValue(data, ["level", "autismLevel"]) },
    { label: "Email", value: data.email },
    { label: "Assessment Completed", value: getFirstValue(data, ["assessmentCompleted", "assessment_completed"]) },
    { label: "Profile Created", value: getFirstValue(data, ["profileCreated", "profile_created", "createdAt"]) },
    { label: "Uid", value: getFirstValue(data, ["uid", "userId"]) },
    { label: "Patient ID", value: patient.id }
  ];

  fieldsToShow.forEach((field) => {
    const row = document.createElement("p");
    const label = document.createElement("span");
    const value = document.createElement("strong");

    label.textContent = `${field.label}: `;
    value.textContent = formatValue(field.value);

    row.append(label, value);
    details.appendChild(row);
  });

  card.appendChild(details);

  card.addEventListener("click", () => showPatientChildrenData(patient));
  card.addEventListener("keydown", (event) => handleCardKeyboard(event, () => showPatientChildrenData(patient)));

  return card;
}

function createAppointmentCard(appointment) {
  const data = appointment.data;
  const card = document.createElement("div");
  card.className = "patient-card appointment-detail";

  const title = document.createElement("h4");
  title.textContent = getFirstValue(data, ["patientName", "name", "fullName", "displayName"]) || "Unknown Patient";
  card.appendChild(title);

  const details = document.createElement("div");
  details.className = "patient-details";

  const fieldsToShow = [
    { label: "Email", value: getFirstValue(data, ["email", "patientEmail"]) },
    { label: "Phone", value: getFirstValue(data, ["phone", "phoneNumber", "mobile"]) },
    { label: "Appointment Date", value: getFirstValue(data, ["appointmentDate", "date", "day", "bookingDate"]) },
    { label: "Appointment Time", value: getFirstValue(data, ["appointmentTime", "time", "slot", "bookingTime"]) },
    { label: "Reason", value: getFirstValue(data, ["reason", "message", "note", "description"]) },
    { label: "Status", value: getFirstValue(data, ["status", "appointmentStatus"]) },
    { label: "Booked At", value: getFirstValue(data, ["createdAt", "bookedAt", "timestamp"]) },
    { label: "Uid", value: getFirstValue(data, ["uid", "userId", "patientId"]) },
    { label: "Appointment ID", value: appointment.id }
  ];

  fieldsToShow.forEach((field) => {
    const row = document.createElement("p");
    const label = document.createElement("span");
    const value = document.createElement("strong");

    label.textContent = `${field.label}: `;
    value.textContent = formatValue(field.value);

    row.append(label, value);
    details.appendChild(row);
  });

  card.appendChild(details);
  return card;
}

function createRecordCard(record) {
  const card = document.createElement("article");
  card.className = "child-record-card";

  const title = document.createElement("h4");
  title.textContent = getFirstValue(record.data, ["title", "name", "taskName", "activity", "date", "day"]) || record.id;
  card.appendChild(title);

  const details = document.createElement("div");
  details.className = "patient-details";

  Object.entries(record.data).forEach(([key, value]) => {
    const row = document.createElement("p");
    const label = document.createElement("span");
    const strong = document.createElement("strong");

    label.textContent = `${key}: `;
    strong.textContent = formatValue(value);
    row.append(label, strong);
    details.appendChild(row);
  });

  if (!Object.keys(record.data).length) {
    details.appendChild(createEmptyState("This record is empty."));
  }

  card.appendChild(details);
  return card;
}

function createRecordSection(titleText, records, emptyText) {
  const section = document.createElement("section");
  section.className = "child-data-section";

  const heading = document.createElement("h3");
  heading.textContent = `${titleText} (${records.length})`;
  section.appendChild(heading);

  if (!records.length) {
    section.appendChild(createEmptyState(emptyText));
    return section;
  }

  records.forEach((record) => {
    section.appendChild(createRecordCard(record));
  });

  return section;
}

function clearPatientDetailArea() {
  selectedPatientId = "";
  clearElement(patientDetailAreaEl);
  patientDetailAreaEl.appendChild(createEmptyState("Click a patient name to show child_daily_tasks and autism_daily_report here."));
}

async function fetchPatientCollection(patient, collectionName) {
  const records = [];
  const seenIds = new Set();
  const patientRef = db.collection("users").doc(patient.id);
  const patientKeys = [
    patient.id,
    getFirstValue(patient.data, ["uid", "userId", "patientId"])
  ].filter(Boolean);

  function addSnapshotRecords(snapshot, source) {
    snapshot.forEach((doc) => {
      const recordId = `${source}/${doc.id}`;

      if (!seenIds.has(recordId)) {
        seenIds.add(recordId);
        records.push({ id: doc.id, data: doc.data() });
      }
    });
  }

  try {
    const subcollectionSnapshot = await patientRef.collection(collectionName).get();
    addSnapshotRecords(subcollectionSnapshot, `users/${patient.id}/${collectionName}`);
  } catch (error) {
    // The fallback queries below can still work if this path is not allowed.
  }

  if (records.length) {
    return records;
  }

  const queryFields = ["uid", "userId", "patientId"];

  for (const key of patientKeys) {
    for (const field of queryFields) {
      try {
        const topLevelSnapshot = await db.collection(collectionName).where(field, "==", key).get();
        addSnapshotRecords(topLevelSnapshot, collectionName);
      } catch (error) {
        // Some projects may not have all fields or rules for every query.
      }
    }
  }

  return records;
}

function renderPatientChildrenData(patient, reports, tasks) {
  clearElement(patientDetailAreaEl);

  const backButton = document.createElement("button");
  backButton.type = "button";
  backButton.className = "panel-back-button";
  backButton.textContent = "Clear selected patient";
  backButton.addEventListener("click", clearPatientDetailArea);
  patientDetailAreaEl.appendChild(backButton);

  patientDetailAreaEl.appendChild(createRecordSection(
    "child_daily_tasks",
    reports,
    "No child_daily_tasks records found."
  ));
  patientDetailAreaEl.appendChild(createRecordSection(
    "autism_daily_report",
    tasks,
    "No autism_daily_report records found."
  ));
}

function renderPatientChildrenError(patient) {
  clearElement(patientDetailAreaEl);

  const backButton = document.createElement("button");
  backButton.type = "button";
  backButton.className = "panel-back-button";
  backButton.textContent = "Clear selected patient";
  backButton.addEventListener("click", clearPatientDetailArea);
  patientDetailAreaEl.appendChild(backButton);
  patientDetailAreaEl.appendChild(createEmptyState("Could not load child data. Check Firestore rules for this patient."));
}

async function showPatientChildrenData(patient) {
  selectedPatientId = patient.id;
  clearElement(patientDetailAreaEl);
  patientDetailAreaEl.appendChild(createEmptyState("Loading child_daily_tasks and autism_daily_report..."));

  try {
    const [reports, tasks] = await Promise.all([
      fetchPatientCollection(patient, "child_daily_tasks"),
      fetchPatientCollection(patient, "autism_daily_report")
    ]);

    reports.sort((a, b) => getRecordSortTime(a) - getRecordSortTime(b));
    tasks.sort((a, b) => getRecordSortTime(a) - getRecordSortTime(b));

    if (selectedPatientId === patient.id) {
      renderPatientChildrenData(patient, reports, tasks);
    }
  } catch (error) {
    if (selectedPatientId === patient.id) {
      renderPatientChildrenError(patient);
    }
  }
}

function renderPatients() {
  if (currentView === "appointments") {
    renderAppointments();
    return;
  }

  const visiblePatients = currentView === "level3"
    ? patients.filter((patient) => isLevelThreePatient(patient.data))
    : patients;

  patientPanelTitleEl.textContent = currentView === "level3"
    ? "Level-3 Patient Details"
    : "All Patient Details";

  patientListEl.innerHTML = "";

  if (!visiblePatients.length) {
    const empty = document.createElement("div");
    empty.className = "empty-state";
    empty.textContent = currentView === "level3"
      ? "No Level-3 patients found."
      : "No patients found.";
    patientListEl.appendChild(empty);
    return;
  }

  visiblePatients.forEach((patient) => {
    patientListEl.appendChild(createPatientCard(patient));
  });
}

function renderAppointments() {
  patientPanelTitleEl.textContent = "Appointment Bookings";
  patientListEl.innerHTML = "";

  if (!appointments.length) {
    const empty = document.createElement("div");
    empty.className = "empty-state";
    empty.textContent = "No appointments found.";
    patientListEl.appendChild(empty);
    return;
  }

  appointments.forEach((appointment) => {
    patientListEl.appendChild(createAppointmentCard(appointment));
  });
}

function showAllPatients() {
  currentView = "all";
  renderPatients();
}

function showLevelThreePatients() {
  currentView = "level3";
  renderPatients();
}

function showAppointments() {
  currentView = "appointments";
  renderAppointments();
}

function handleCardKeyboard(event, callback) {
  if (event.key === "Enter" || event.key === " ") {
    event.preventDefault();
    callback();
  }
}

function formatMessageTime(value) {
  const date = toDate(value);

  if (!date) {
    return "Just now";
  }

  return date.toLocaleString([], {
    month: "short",
    day: "numeric",
    hour: "2-digit",
    minute: "2-digit"
  });
}

function createDashboardMessage(doc) {
  const data = doc.data();
  const roomDoc = doc.ref.parent.parent;
  const roomId = roomDoc ? roomDoc.id : "";
  const item = document.createElement("article");
  const isUnread = isUnreadDashboardMessage(roomId, data);

  item.className = data.role === "patient"
    ? "dashboard-message patient-message"
    : "dashboard-message";

  if (isUnread) {
    item.classList.add("unread-message");
  }

  const meta = document.createElement("div");
  meta.className = "dashboard-message-meta";
  meta.textContent = `${data.senderName || "Unknown"} - ${data.role || "user"} - ${formatMessageTime(data.time)}`;

  if (isUnread) {
    const badge = document.createElement("span");
    badge.className = "unread-badge";
    badge.textContent = "NEW";
    meta.appendChild(badge);
  }

  const text = document.createElement("p");
  text.textContent = data.message || "";

  const reply = document.createElement("a");
  reply.className = "dashboard-message-reply";
  reply.href = roomId ? `chat.html?room=${encodeURIComponent(roomId)}` : "chat.html";
  reply.textContent = "Reply";

  item.append(meta, text, reply);
  return item;
}

function renderDashboardMessages(snapshot) {
  dashboardMessagesEl.innerHTML = "";
  let visibleMessages = 0;

  if (snapshot.empty) {
    const empty = document.createElement("div");
    empty.className = "empty-state";
    empty.textContent = "No patient messages yet.";
    dashboardMessagesEl.appendChild(empty);
    return;
  }

  snapshot.forEach((doc) => {
    const data = doc.data();

    if (data.role === "patient") {
      dashboardMessagesEl.appendChild(createDashboardMessage(doc));
      visibleMessages++;
    }
  });

  if (!visibleMessages) {
    const empty = document.createElement("div");
    empty.className = "empty-state";
    empty.textContent = "No patient messages yet.";
    dashboardMessagesEl.appendChild(empty);
  }
}

function renderDashboardMessagesError() {
  dashboardMessagesEl.innerHTML = "";

  const error = document.createElement("div");
  error.className = "empty-state";
  error.textContent = "Could not load patient messages. Check Firestore rules.";
  dashboardMessagesEl.appendChild(error);
}

allPatientsCardEl.addEventListener("click", showAllPatients);
allPatientsCardEl.addEventListener("keydown", (event) => handleCardKeyboard(event, showAllPatients));

criticalCardEl.addEventListener("click", showLevelThreePatients);
criticalCardEl.addEventListener("keydown", (event) => handleCardKeyboard(event, showLevelThreePatients));

appointmentsCardEl.addEventListener("click", showAppointments);
appointmentsCardEl.addEventListener("keydown", (event) => handleCardKeyboard(event, showAppointments));

// Realtime listener
db.collection("users").onSnapshot((snapshot) => {
  let totalPatients = 0;
  let criticalCases = 0;
  const nextPatients = [];

  snapshot.forEach((doc) => {
    const data = doc.data();
    totalPatients++;
    nextPatients.push({ id: doc.id, data });

    if (isLevelThreePatient(data)) {
      criticalCases++;
    }

  });

  patients = nextPatients;

  patientsEl.innerText = totalPatients;
  activeEl.innerText = totalPatients;
  criticalEl.innerText = criticalCases;

  renderPatients();
});

db.collection("appointments")
  .onSnapshot((snapshot) => {
    const nextAppointments = [];

    snapshot.forEach((doc) => {
      nextAppointments.push({ id: doc.id, data: doc.data() });
    });

    appointments = nextAppointments.sort((a, b) => getAppointmentSortTime(b) - getAppointmentSortTime(a));
    todayEl.innerText = appointments.length;

    if (currentView === "appointments") {
      renderAppointments();
    }
  }, () => {
    todayEl.innerText = "0";

    if (currentView === "appointments") {
      patientPanelTitleEl.textContent = "Appointment Bookings";
      patientListEl.innerHTML = "";

      const error = document.createElement("div");
      error.className = "empty-state";
      error.textContent = "Could not load appointments. Check Firestore rules for appointments.";
      patientListEl.appendChild(error);
    }
  });

db.collectionGroup("messages")
  .orderBy("time", "desc")
  .limit(24)
  .onSnapshot(renderDashboardMessages, renderDashboardMessagesError);
