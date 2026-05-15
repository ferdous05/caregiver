const firebaseConfig = {
  apiKey: "AIzaSyAipxzixRvKGd1I6Xs31L0VPDBEFWbVcho",
  authDomain: "caregiver-45467.firebaseapp.com",
  projectId: "caregiver-45467",
  storageBucket: "caregiver-45467.appspot.com",
  messagingSenderId: "279735235140",
  appId: "1:279732525140:web:f909f2e81c109871db35c1"
};

firebase.initializeApp(firebaseConfig);
const db = firebase.firestore();

const chatListEl = document.getElementById("chatList");
const chatTitleEl = document.getElementById("chatTitle");
const chatSubtitleEl = document.getElementById("chatSubtitle");
const messagesEl = document.getElementById("messages");
const messageFormEl = document.getElementById("messageForm");
const msgInputEl = document.getElementById("msgInput");
const sendButtonEl = document.getElementById("sendButton");

const doctorId = "doctor1";
const doctorName = "Doctor";
const requestedRoom = new URLSearchParams(window.location.search).get("room");
const seenRoomsKey = "doctorSeenChatRooms";

let currentRoom = "";
let unsubscribeMessages = null;
let pendingRoomToOpen = requestedRoom || "";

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

function formatTime(value) {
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

function clearElement(element) {
  element.innerHTML = "";
}

function getSeenRooms() {
  try {
    return JSON.parse(localStorage.getItem(seenRoomsKey)) || {};
  } catch (error) {
    return {};
  }
}

function markRoomAsSeen(roomId) {
  const seenRooms = getSeenRooms();
  seenRooms[roomId] = Date.now();
  localStorage.setItem(seenRoomsKey, JSON.stringify(seenRooms));
}

function isUnreadPatientMessage(roomId, messageData) {
  if (!messageData || messageData.role !== "patient") {
    return false;
  }

  const messageDate = toDate(messageData.time);
  if (!messageDate) {
    return roomId !== currentRoom;
  }

  const seenAt = getSeenRooms()[roomId] || 0;
  return messageDate.getTime() > seenAt;
}

function showEmptyMessage(text) {
  clearElement(messagesEl);

  const empty = document.createElement("div");
  empty.className = "empty-chat";
  empty.textContent = text;
  messagesEl.appendChild(empty);
}

function showChatStatus(text, isError) {
  chatSubtitleEl.textContent = text;
  chatSubtitleEl.classList.toggle("error-text", Boolean(isError));
}

function getChatName(roomId, data) {
  return data.patientName || data.senderName || data.lastSenderName || roomId.replace(/^room_/, "");
}

function getPatientNameFromMessage(data) {
  if (data.role === "patient" && data.senderName) {
    return data.senderName;
  }

  return "";
}

async function findPatientName(roomId, fallbackName) {
  const snapshot = await db
    .collection("chats")
    .doc(roomId)
    .collection("messages")
    .orderBy("time", "desc")
    .limit(20)
    .get();

  let patientName = "";

  snapshot.forEach((doc) => {
    if (!patientName) {
      patientName = getPatientNameFromMessage(doc.data());
    }
  });

  return patientName || fallbackName;
}

async function updateChatPreview(roomId, elements, fallbackName) {
  try {
    const snapshot = await db
      .collection("chats")
      .doc(roomId)
      .collection("messages")
      .orderBy("time", "desc")
      .limit(20)
      .get();

    let patientName = "";
    let latestMessage = null;

    snapshot.forEach((doc) => {
      const data = doc.data();

      if (!latestMessage) {
        latestMessage = data;
      }

      if (!patientName) {
        patientName = getPatientNameFromMessage(data);
      }
    });

    elements.name.textContent = patientName || fallbackName;

    if (latestMessage) {
      elements.preview.textContent = latestMessage.message || "No messages yet";
      elements.time.textContent = formatTime(latestMessage.time);
    }

    elements.button.classList.toggle("unread", isUnreadPatientMessage(roomId, latestMessage));

    if (currentRoom === roomId) {
      chatTitleEl.textContent = elements.name.textContent;
    }
  } catch (error) {
    elements.name.textContent = fallbackName;
  }
}

function renderChatList(snapshot) {
  clearElement(chatListEl);

  if (snapshot.empty) {
    const empty = document.createElement("div");
    empty.className = "empty-chat";
    empty.textContent = "No patient chats yet.";
    chatListEl.appendChild(empty);
    return;
  }

  snapshot.forEach((doc) => {
    const data = doc.data();
    const button = document.createElement("button");
    button.type = "button";
    button.className = doc.id === currentRoom ? "chat-item active" : "chat-item";
    button.dataset.roomId = doc.id;

    const name = document.createElement("strong");
    const fallbackName = getChatName(doc.id, data);
    name.textContent = fallbackName;

    const preview = document.createElement("small");
    preview.textContent = data.lastMessage || "No messages yet";

    const time = document.createElement("span");
    time.textContent = formatTime(data.updatedAt);

    button.append(name, preview, time);
    updateChatPreview(doc.id, { button, name, preview, time }, fallbackName);
    button.addEventListener("click", () => openChat(doc.id, name.textContent));
    chatListEl.appendChild(button);

    if (pendingRoomToOpen === doc.id) {
      pendingRoomToOpen = "";
      openChat(doc.id, name.textContent);
    }
  });
}

function renderChatListError() {
  clearElement(chatListEl);

  const error = document.createElement("div");
  error.className = "empty-chat error";
  error.textContent = "Could not load chats. Check Firestore rules for chats.";
  chatListEl.appendChild(error);
}

function renderMessage(doc) {
  const data = doc.data();
  const message = document.createElement("article");
  const isDoctor = data.role === "doctor" || data.senderId === doctorId;

  message.className = isDoctor ? "msg me" : "msg other";

  const meta = document.createElement("div");
  meta.className = "message-meta";
  meta.textContent = `${data.senderName || "Unknown"} - ${formatTime(data.time)}`;

  const text = document.createElement("p");
  text.textContent = data.message || "";

  message.append(meta, text);
  messagesEl.appendChild(message);
}

function openChat(roomId, patientName) {
  currentRoom = roomId;
  chatTitleEl.textContent = patientName || "Patient Chat";
  showChatStatus(roomId, false);
  msgInputEl.disabled = false;
  sendButtonEl.disabled = false;
  msgInputEl.focus();
  markRoomAsSeen(roomId);

  document.querySelectorAll(".chat-item").forEach((item) => {
    const isActive = item.dataset.roomId === roomId;
    item.classList.toggle("active", isActive);

    if (isActive) {
      item.classList.remove("unread");
    }
  });

  if (unsubscribeMessages) {
    unsubscribeMessages();
  }

  unsubscribeMessages = db
    .collection("chats")
    .doc(roomId)
    .collection("messages")
    .orderBy("time", "asc")
    .onSnapshot((snapshot) => {
      clearElement(messagesEl);

      if (snapshot.empty) {
        showEmptyMessage("No messages yet.");
        return;
      }

      snapshot.forEach(renderMessage);
      messagesEl.scrollTop = messagesEl.scrollHeight;
    }, () => {
      showEmptyMessage("Could not load this conversation.");
    });
}

async function sendMessage(text) {
  if (!currentRoom || !text) {
    return;
  }

  const chatRef = db.collection("chats").doc(currentRoom);

  await chatRef.collection("messages").add({
    message: text,
    senderId: doctorId,
    senderName: doctorName,
    role: "doctor",
    time: firebase.firestore.FieldValue.serverTimestamp()
  });

  await chatRef.set({
    lastMessage: text,
    lastSenderId: doctorId,
    lastSenderName: doctorName,
    lastSenderRole: "doctor",
    updatedAt: firebase.firestore.FieldValue.serverTimestamp()
  }, { merge: true });
}

messageFormEl.addEventListener("submit", async (event) => {
  event.preventDefault();

  const text = msgInputEl.value.trim();
  if (!currentRoom) {
    showChatStatus("Select a patient before replying.", true);
    return;
  }

  if (!text) {
    return;
  }

  msgInputEl.value = "";
  sendButtonEl.disabled = true;

  try {
    await sendMessage(text);
    showChatStatus(currentRoom, false);
  } catch (error) {
    msgInputEl.value = text;
    showChatStatus("Reply was not sent. Check Firestore write rules for chats.", true);
  } finally {
    sendButtonEl.disabled = false;
    msgInputEl.focus();
  }
});

db.collection("chats")
  .orderBy("updatedAt", "desc")
  .onSnapshot(renderChatList, renderChatListError);

if (requestedRoom) {
  openChat(requestedRoom, "Patient Chat");

  findPatientName(requestedRoom, "Patient Chat")
    .then((patientName) => {
      if (currentRoom === requestedRoom) {
        chatTitleEl.textContent = patientName;
      }
    })
    .catch(() => {
      chatTitleEl.textContent = "Patient Chat";
    });
}
