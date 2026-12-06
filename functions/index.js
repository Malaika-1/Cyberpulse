
const { initializeApp } = require("firebase-admin/app");
const { getDatabase } = require("firebase-admin/database");
const { getMessaging } = require("firebase-admin/messaging");

const {
  onValueWritten,
  onValueCreated,
} = require("firebase-functions/v2/database");

const { logger } = require("firebase-functions");

// ============================================================
// FIREBASE INITIALIZATION
// ============================================================

initializeApp({
  databaseURL:
    "https://cyberpulse-540e0-default-rtdb.firebaseio.com",
});

const db = getDatabase();
const messaging = getMessaging();

const REGION = "us-central1";
const INSTANCE = "cyberpulse-540e0-default-rtdb";
const LOW_BATTERY_THRESHOLD = 20;

// Never send real push notifications from local emulator.
const IS_FUNCTIONS_EMULATOR =
  process.env.FUNCTIONS_EMULATOR === "true";

// ============================================================
// COMMON NOTIFICATION FUNCTION
// ============================================================

async function sendDeviceNotification({
  deviceId,
  preferenceKey,
  title,
  body,
  eventType,
  eventId,
}) {
  try {
    // 1. Find the device owner.
    const ownerSnapshot = await db
      .ref(`cyberpulse/devices/${deviceId}/ownerUid`)
      .get();

    if (!ownerSnapshot.exists()) {
      logger.warn("Device has no owner", { deviceId });
      return;
    }

    const uid = ownerSnapshot.val();

    if (typeof uid !== "string" || !uid.trim()) {
      logger.warn("Invalid device owner UID", { deviceId });
      return;
    }

    // 2. Check the user's notification preference.
    const preferenceSnapshot = await db
      .ref(`users/${uid}/notificationSettings/${preferenceKey}`)
      .get();

    // Preferences default to enabled if not configured.
    if (
      preferenceSnapshot.exists() &&
      preferenceSnapshot.val() === false
    ) {
      logger.info("Notification disabled by user", {
        uid,
        preferenceKey,
      });
      return;
    }

    // 3. LOCAL EMULATOR DRY RUN.
    // Do not retrieve tokens or send real FCM messages.
    if (IS_FUNCTIONS_EMULATOR) {
      logger.info("[DRY RUN] Notification would be sent", {
        uid,
        deviceId,
        preferenceKey,
        title,
        body,
        eventType,
        eventId: eventId || "",
      });

      return;
    }

    // 4. Retrieve registered FCM tokens.
    const tokensSnapshot = await db
      .ref(`users/${uid}/fcmTokens`)
      .get();

    if (!tokensSnapshot.exists()) {
      logger.warn("No FCM tokens registered", { uid });
      return;
    }

    const tokens = [];

    tokensSnapshot.forEach((child) => {
      const tokenData = child.val();

      if (
        tokenData &&
        typeof tokenData.token === "string" &&
        tokenData.token.trim() &&
        tokenData.enabled !== false
      ) {
        tokens.push(tokenData.token);
      }
    });

    if (tokens.length === 0) {
      logger.warn("No enabled FCM tokens", { uid });
      return;
    }

    // 5. Send notifications in batches of 500.
    for (let i = 0; i < tokens.length; i += 500) {
      const batch = tokens.slice(i, i + 500);

      const response = await messaging.sendEachForMulticast({
        tokens: batch,

        notification: {
          title,
          body,
        },

        data: {
          title,
          body,
          type: eventType,
          deviceId,
          eventId: eventId || "",
        },

        android: {
          priority: "high",
          notification: {
            channelId: "cyberpulse_alerts",
            sound: "default",
          },
        },
      });

      logger.info("FCM notification result", {
        deviceId,
        uid,
        successCount: response.successCount,
        failureCount: response.failureCount,
        eventType,
      });
    }
  } catch (error) {
    logger.error("Notification sending failed", {
      deviceId,
      eventType,
      error: error.message,
    });
  }
}

// ============================================================
// 1. DEVICE ONLINE / OFFLINE
//
// Database path:
// cyberpulse/devices/{deviceId}/status/online
//
// Trigger:
// When online changes true <-> false.
// ============================================================

exports.onDeviceStatusChanged = onValueWritten(
  {
    ref: "/cyberpulse/devices/{deviceId}/status/online",
    instance: INSTANCE,
    region: REGION,
  },
  async (event) => {
    const before = event.data.before;
    const after = event.data.after;

    if (!after.exists()) return;

    const newValue = after.val();
    const oldValue = before.exists() ? before.val() : null;

    // Ignore unchanged values and the first write.
    if (newValue === oldValue) return;

    if (typeof newValue !== "boolean") {
      logger.warn("Invalid online status", {
        deviceId: event.params.deviceId,
        value: newValue,
      });
      return;
    }

    const online = newValue;

    await sendDeviceNotification({
      deviceId: event.params.deviceId,
      preferenceKey: "deviceStatus",
      title: online
        ? "CyberPulse Online"
        : "CyberPulse Offline",
      body: online
        ? "Your CyberPulse device is now online."
        : "Your CyberPulse device has gone offline.",
      eventType: "deviceStatus",
    });
  }
);

// ============================================================
// 2. LOW BATTERY
//
// Database path:
// cyberpulse/devices/{deviceId}/status/battery
//
// Trigger:
// When battery first reaches or falls below 20%.
// ============================================================

exports.onLowBattery = onValueWritten(
  {
    ref: "/cyberpulse/devices/{deviceId}/status/battery",
    instance: INSTANCE,
    region: REGION,
  },
  async (event) => {
    const after = event.data.after;
    const before = event.data.before;

    if (!after.exists()) return;

    const battery = Number(after.val());

    if (
      !Number.isFinite(battery) ||
      battery < 0 ||
      battery > 100
    ) {
      logger.warn("Invalid battery value", {
        deviceId: event.params.deviceId,
        value: after.val(),
      });
      return;
    }

    const previousBattery = before.exists()
      ? Number(before.val())
      : null;

    // Notify only when battery crosses the threshold.
    const crossedThreshold =
      battery <= LOW_BATTERY_THRESHOLD &&
      (
        previousBattery === null ||
        previousBattery > LOW_BATTERY_THRESHOLD
      );

    if (!crossedThreshold) return;

    await sendDeviceNotification({
      deviceId: event.params.deviceId,
      preferenceKey: "lowBattery",
      title: "Low Battery Warning",
      body:
        `Your CyberPulse battery is at ${battery}%. ` +
        "Please recharge it.",
      eventType: "lowBattery",
    });
  }
);

// ============================================================
// 3. SECURITY ALERTS
//
// Database path:
// cyberpulse/devices/{deviceId}/alerts/{alertId}
//
// Trigger:
// Whenever a new alert is created.
// ============================================================

exports.onSecurityAlert = onValueCreated(
  {
    ref: "/cyberpulse/devices/{deviceId}/alerts/{alertId}",
    instance: INSTANCE,
    region: REGION,
  },
  async (event) => {
    const alert = event.data.val();

    if (!alert || typeof alert !== "object") return;

    await sendDeviceNotification({
      deviceId: event.params.deviceId,
      preferenceKey: "securityAlerts",
      title:
        typeof alert.title === "string"
          ? alert.title
          : "CyberPulse Security Alert",
      body:
        typeof alert.body === "string"
          ? alert.body
          : "A new security event was detected.",
      eventType: "securityAlert",
      eventId: event.params.alertId,
    });
  }
);

// ============================================================
// 4. EXPERIMENT ALERTS
//
// Database path:
// cyberpulse/devices/{deviceId}/experiments/{experimentId}
//
// Trigger:
// Whenever a new experiment event is created.
// ============================================================

exports.onExperimentAlert = onValueCreated(
  {
    ref: "/cyberpulse/devices/{deviceId}/experiments/{experimentId}",
    instance: INSTANCE,
    region: REGION,
  },
  async (event) => {
    const experiment = event.data.val();

    if (!experiment || typeof experiment !== "object") return;

    await sendDeviceNotification({
      deviceId: event.params.deviceId,
      preferenceKey: "experimentAlerts",
      title:
        typeof experiment.title === "string"
          ? experiment.title
          : "Experiment Update",
      body:
        typeof experiment.body === "string"
          ? experiment.body
          : "A new experiment event was recorded.",
      eventType: "experimentAlert",
      eventId: event.params.experimentId,
    });
  }
);
