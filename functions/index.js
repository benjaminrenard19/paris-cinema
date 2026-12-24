// Sloth Cinema's only server code: a push notification for each invitation to play the film of the day
// with friends, so it reaches a phone whose app is closed (the app reads its mailbox only while open).
//
// Trigger: a new note in mail/<uid>/<key> (written by a phone, checked by database.rules.json).
// Sent only for an invitation ("d" note, m: race or team) that the server confirms: the duo exists,
// the sender started it, the recipient is invited, and it hasn't started or waited more than a day.
// The device token comes from push/<uid> = {t: APNs token, e: "prod" or "sandbox", l: "fr" or "en"},
// written by the app itself and readable by nobody else.
//
// Secrets and settings (set once, see README):
//   APNS_KEY     the .p8 key for Apple Push Notifications, as a Secret Manager secret
//   APNS_KEY_ID  that key's ID (functions/.env)

const { onValueCreated } = require("firebase-functions/v2/database");
const { defineSecret, defineString } = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const crypto = require("crypto");
const http2 = require("http2");

admin.initializeApp();

const APNS_KEY = defineSecret("APNS_KEY");
const APNS_KEY_ID = defineString("APNS_KEY_ID");
const TEAM_ID = "C8X93FV7HX";
const TOPIC = "com.benjaminrenard.pariscinema";
const JOIN_WINDOW_MS = 24 * 60 * 60 * 1000;

// APNs wants a provider token signed with the key, refreshed at most every 20 to 60 minutes
let cached = { token: "", at: 0 };
function providerToken() {
  const now = Math.floor(Date.now() / 1000);
  if (cached.token && now - cached.at < 40 * 60) return cached.token;
  const part = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
  const unsigned = `${part({ alg: "ES256", kid: APNS_KEY_ID.value() })}.${part({ iss: TEAM_ID, iat: now })}`;
  const sig = crypto.sign("sha256", Buffer.from(unsigned), { key: APNS_KEY.value(), dsaEncoding: "ieee-p1363" });
  cached = { token: `${unsigned}.${sig.toString("base64url")}`, at: now };
  return cached.token;
}

function sendPush(device, sandbox, payload, collapseId) {
  return new Promise((resolve) => {
    const client = http2.connect(sandbox ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com");
    client.on("error", (e) => resolve({ status: 0, body: String(e) }));
    const req = client.request({
      ":method": "POST",
      ":path": `/3/device/${device}`,
      authorization: `bearer ${providerToken()}`,
      "apns-topic": TOPIC,
      "apns-push-type": "alert",
      "apns-priority": "10",
      // An invitation is open for a day at most: don't deliver it later
      "apns-expiration": String(Math.floor((Date.now() + JOIN_WINDOW_MS) / 1000)),
      "apns-collapse-id": collapseId,
    });
    let status = 0;
    let body = "";
    req.setEncoding("utf8");
    req.on("response", (h) => { status = h[":status"]; });
    req.on("data", (c) => { body += c; });
    req.on("end", () => { client.close(); resolve({ status, body }); });
    req.on("error", (e) => { client.close(); resolve({ status: 0, body: String(e) }); });
    req.end(JSON.stringify(payload));
  });
}

// The same words as the app's own notification (FilmDuo.swift notifyInvite, Localizable.strings)
const TEXT = {
  en: {
    race: (who, n) => (n > 0 ? `🏁 ${who} challenges you and ${n} others to a race` : `🏁 ${who} challenges you to a race`),
    team: (who, n) => (n > 0 ? `🤝 ${who} wants to find the film with you and ${n} others` : `🤝 ${who} wants to find the film with you`),
    today: "Today's film of the day",
    day: (d) => `Film of the day, ${d}`,
    body: (when) => `${when}: tap to join.`,
    friend: "A friend",
    locale: "en-GB",
  },
  fr: {
    race: (who, n) => (n > 0 ? `🏁 ${who} vous défie à la course, avec ${n} autres` : `🏁 ${who} vous défie à la course`),
    team: (who, n) => (n > 0 ? `🤝 ${who} veut trouver le film avec vous et ${n} autres` : `🤝 ${who} veut trouver le film avec vous`),
    today: "Le film du jour",
    day: (d) => `Film du jour, ${d}`,
    body: (when) => `${when} : touchez pour rejoindre.`,
    friend: "Un ami",
    locale: "fr-FR",
  },
};

function parisDay(date) {
  // YYYY-MM-DD in Paris, like the app's D.today
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Paris", year: "numeric", month: "2-digit", day: "2-digit" }).format(date);
}

exports.invitePush = onValueCreated(
  {
    ref: "/mail/{uid}/{key}",
    instance: "sloth-cinema-default-rtdb",
    region: "europe-west1",
    secrets: [APNS_KEY],
    memory: "256MiB",
    maxInstances: 5,
    timeoutSeconds: 20,
  },
  async (event) => {
    const m = event.data.val();
    const { uid, key } = event.params;
    if (!m || m.k !== "d" || (m.m !== "race" && m.m !== "team") || typeof m.d !== "string" || !/^[A-Za-z0-9]{12,24}$/.test(m.d)) return;

    const db = admin.database();
    const [duoSnap, pushSnap] = await Promise.all([db.ref(`duos/${m.d}`).get(), db.ref(`push/${uid}`).get()]);
    const duo = duoSnap.val();
    const push = pushSnap.val();
    if (!duo || duo.o !== m.u || duo.m !== m.m || !duo.p || duo.p[uid] !== true) return;
    if (typeof duo.ts !== "number" || Date.now() - duo.ts > JOIN_WINDOW_MS || duo.v) return;
    if (!push || typeof push.t !== "string" || !/^[0-9a-f]{64,200}$/i.test(push.t)) return;

    const t = push.l === "fr" ? TEXT.fr : TEXT.en;
    const named = (typeof m.n === "string" && m.n.trim()) || (duo.n && typeof duo.n[m.u] === "string" && duo.n[m.u].trim()) || "";
    const who = named.slice(0, 24) || t.friend;
    const others = Math.max(0, Object.keys(duo.p).length - 1);
    let when = t.today;
    if (typeof duo.d === "string" && duo.d !== parisDay(new Date())) {
      const [y, mo, d] = duo.d.split("-").map(Number);
      when = t.day(new Intl.DateTimeFormat(t.locale, { day: "numeric", month: "long", timeZone: "UTC" }).format(new Date(Date.UTC(y, mo - 1, d))));
    }

    const payload = {
      aps: { alert: { title: t[m.m](who, others), body: t.body(when) }, sound: "default", "thread-id": "duo" },
      // Read by the app (Notifier): a tap opens this game; "mail" stops it showing the same invitation twice
      type: "duo",
      value: m.d,
      mail: key,
    };
    const r = await sendPush(push.t, push.e === "sandbox", payload, `duo-${m.d}`.slice(0, 64));
    if (r.status === 200) return;
    logger.warn("APNs refused the invitation push", { status: r.status, body: r.body });
    // A phone that deleted the app, or a token from the other environment: forget it
    if (r.status === 410 || /BadDeviceToken|Unregistered|DeviceTokenNotForTopic/.test(r.body)) {
      await db.ref(`push/${uid}`).remove();
    }
  }
);
