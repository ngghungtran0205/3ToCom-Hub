const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const express = require('express');
const { initializeApp, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const firebaseConfigPath = path.join(__dirname, 'firebase-applet-config.json');
const firebaseConfig = JSON.parse(fs.readFileSync(firebaseConfigPath, 'utf8'));

const adminApp = getApps().length
  ? getApps()[0]
  : initializeApp({ projectId: firebaseConfig.projectId });

const adminAuth = getAuth(adminApp);
const db = getFirestore(adminApp, firebaseConfig.firestoreDatabaseId);

const app = express();
app.use(express.json({ limit: '512kb' }));

// CORS for Roblox executors & web clients
app.use((req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Trackstat-Key');
  if (req.method === 'OPTIONS') {
    return res.sendStatus(204);
  }
  next();
});

function num(v, fallback = 0) {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
}

function str(v, maxLen = 120, fallback = '') {
  if (v === undefined || v === null) return fallback;
  return String(v).slice(0, maxLen);
}

function sanitizeDocId(raw) {
  return String(raw || 'unknown')
    .replace(/[^a-zA-Z0-9_-]/g, '_')
    .slice(0, 64);
}

async function verifyBearerToken(req, res, next) {
  const authHeader = req.headers.authorization || '';
  if (!authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Missing Authorization Bearer token' });
  }
  const idToken = authHeader.slice(7).trim();
  if (!idToken) {
    return res.status(401).json({ error: 'Empty ID token' });
  }
  try {
    const decoded = await adminAuth.verifyIdToken(idToken);
    req.user = decoded;
    return next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid or expired ID token' });
  }
}

async function saveSnapshotForOwner(ownerId, body) {
  const acc = body.Account || {};
  const perf = body.Performance || {};
  const status = body.Status || {};
  const cur = body.Currencies || {};
  const prog = body.Progression || {};
  const pets = body.Pets || {};
  const items = body.Items || {};

  const username = str(acc.Username || body.username || 'Unknown', 64, 'Unknown');
  const displayName = str(acc.DisplayName || username, 64, username);
  const rawKey = acc.UserId && Number(acc.UserId) > 0 ? String(acc.UserId) : username;
  const accountKey = sanitizeDocId(rawKey);
  const docId = `${sanitizeDocId(ownerId)}_${accountKey}`;
  const now = Date.now();

  const topRare =
    (Array.isArray(pets.GargantuanList) && pets.GargantuanList[0]) ||
    (Array.isArray(pets.TitanicList) && pets.TitanicList[0]) ||
    (Array.isArray(pets.HugeList) && pets.HugeList[0]) ||
    str(body.topRare, 120, 'None');

  const record = {
    ownerId: str(ownerId, 128),
    accountKey,
    username,
    displayName,
    uptimeText: str(body.UptimeText || '00:00:00', 32, '00:00:00'),
    fps: Math.max(0, Math.round(num(perf.FPS))),
    ping: Math.max(0, Math.round(num(perf.Ping))),
    doing: str(status.Doing || 'Tracking', 160, 'Tracking'),
    next: str(status.Next || 'Idle', 160, 'Idle'),
    diamonds: num(cur.Diamonds),
    diamondsDelta: num(cur.DiamondsDelta),
    diamondsPerHour: num(cur.DiamondsPerHour),
    coins: num(cur.Coins),
    eventCoins: num(cur.EventCoins),
    eventCoinsDelta: num(cur.EventCoinsDelta),
    eventCoinsPerHour: num(cur.EventCoinsPerHour),
    rank: Math.max(0, Math.round(num(prog.Rank))),
    maxRank: Math.max(0, Math.round(num(prog.MaxRank))),
    rebirth: Math.max(0, Math.round(num(prog.Rebirth))),
    maxRebirth: Math.max(0, Math.round(num(prog.MaxRebirth))),
    unlockedZonesCount: Math.max(0, Math.round(num(prog.UnlockedZonesCount))),
    bestZoneName: str(prog.BestZoneName || 'Unknown', 80, 'Unknown'),
    inChristmasRng: Boolean(prog.InChristmasRng),
    eventZonesCount: Math.max(0, Math.round(num(prog.EventZonesCount))),
    eventUpgradesCount: Math.max(0, Math.round(num(prog.EventUpgradesCount))),
    totalPets: Math.max(0, Math.round(num(pets.Total))),
    huges: Math.max(0, Math.round(num(pets.Huges))),
    titanics: Math.max(0, Math.round(num(pets.Titanics))),
    gargantuans: Math.max(0, Math.round(num(pets.Gargantuans))),
    eventOwnedCount: Math.max(0, Math.round(num(pets.EventOwnedCount))),
    eventTargetCount: Math.max(1, Math.round(num(pets.EventTargetCount, 34))),
    eggs: Math.max(0, Math.round(num(items.Eggs))),
    dice: Math.max(0, Math.round(num(items.Dice))),
    keys: Math.max(0, Math.round(num(items.Keys))),
    tickets: Math.max(0, Math.round(num(items.Tickets))),
    topRare: str(topRare, 120, 'None'),
    updatedAt: now,
  };

  await db.collection('accounts').doc(docId).set(record, { merge: true });

  // Record any newly obtained Huge / Titanic / Gargantuan drops
  const newDrops = Array.isArray(pets.NewRareDrops) ? pets.NewRareDrops.slice(0, 10) : [];
  for (const drop of newDrops) {
    if (!drop || typeof drop !== 'object') continue;
    const tier = str(drop.tier || 'Huge', 32);
    if (!['Huge', 'Titanic', 'Gargantuan'].includes(tier)) continue;
    await db.collection('rareDrops').add({
      ownerId: str(ownerId, 128),
      username,
      petName: str(drop.name || drop.label || 'Unknown Pet', 100),
      tier,
      label: str(drop.label || drop.name || 'Unknown Pet', 120),
      createdAt: now,
    });
  }

  return { docId, updatedAt: now, rareDropsLogged: newDrops.length };
}

// Serve public Firebase client config (safe public Web SDK config)
app.get('/firebase-applet-config.json', (req, res) => {
  res.json(firebaseConfig);
});

app.get('/health', (req, res) => {
  res.json({ ok: true, time: Date.now() });
});

// Generate or rotate the signed-in user's Roblox ingest key
app.post('/api/key/regenerate', verifyBearerToken, async (req, res) => {
  try {
    const uid = req.user.uid;
    const apiKey = '3tc_' + crypto.randomBytes(24).toString('hex');
    const now = Date.now();
    const docRef = db.collection('trackstatKeys').doc(uid);
    const existing = await docRef.get();
    const payload = {
      ownerId: uid,
      apiKey,
      createdAt: existing.exists ? existing.data().createdAt || now : now,
      updatedAt: now,
    };
    await docRef.set(payload);
    return res.json({ ok: true, apiKey, updatedAt: now });
  } catch (err) {
    console.error('Key regenerate error:', err);
    return res.status(500).json({ error: 'Failed to generate ingest key' });
  }
});

// Ingest live snapshot from Roblox PS99Trackstat.lua using X-Trackstat-Key
app.post('/api/ingest', async (req, res) => {
  try {
    const apiKey = str(req.headers['x-trackstat-key'] || req.query.key || '', 128).trim();
    if (!apiKey || !apiKey.startsWith('3tc_')) {
      return res.status(401).json({ error: 'Missing or invalid X-Trackstat-Key header' });
    }
    const snap = await db
      .collection('trackstatKeys')
      .where('apiKey', '==', apiKey)
      .limit(1)
      .get();

    if (snap.empty) {
      return res.status(403).json({ error: 'Unrecognized trackstat key' });
    }

    const ownerId = snap.docs[0].data().ownerId;
    if (!ownerId) {
      return res.status(403).json({ error: 'Invalid key owner' });
    }

    const result = await saveSnapshotForOwner(ownerId, req.body || {});
    return res.json({ ok: true, ...result });
  } catch (err) {
    console.error('Ingest error:', err);
    return res.status(500).json({ error: 'Failed to save snapshot' });
  }
});

// Send a sample snapshot from the dashboard (requires Google Sign-In ID token)
app.post('/api/ingest/demo', verifyBearerToken, async (req, res) => {
  try {
    const uid = req.user.uid;
    const sample = {
      UptimeText: '02:14:38',
      Account: {
        Username: '3TC_Kaitun_01',
        DisplayName: 'SlenderFarm',
        UserId: 990001,
      },
      Performance: { FPS: 30, Ping: 48 },
      Status: {
        Doing: 'Rolling & Upgrading ChristmasRNG (21/34 Pets)',
        Next: 'Claim Winter 2026 Pass & Break Event Chest',
      },
      Currencies: {
        Diamonds: 48250000,
        DiamondsDelta: 6420000,
        DiamondsPerHour: 2860000,
        Coins: 9400000000,
        EventCoins: 18450000,
        EventCoinsDelta: 4250000,
        EventCoinsPerHour: 1920000,
      },
      Progression: {
        Rank: 24,
        MaxRank: 33,
        Rebirth: 9,
        MaxRebirth: 9,
        UnlockedZonesCount: 239,
        BestZoneName: 'Kawaii Alley',
        InChristmasRng: true,
        EventZonesCount: 3,
        EventUpgradesCount: 42,
      },
      Pets: {
        Total: 1420,
        Huges: 14,
        Titanics: 1,
        Gargantuans: 0,
        EventOwnedCount: 21,
        EventTargetCount: 34,
        HugeList: ['[RB] Huge Frostfire Bison', 'Huge Blizzard Lion'],
        TitanicList: ['Titanic Arcane Aurora Cat'],
        GargantuanList: [],
        NewRareDrops: [
          {
            name: 'Huge Frostfire Bison',
            tier: 'Huge',
            label: '[RB] Huge Frostfire Bison',
          },
        ],
      },
      Items: {
        Eggs: 12,
        Dice: 38,
        Keys: 19,
        Tickets: 45,
      },
    };
    const result = await saveSnapshotForOwner(uid, sample);
    return res.json({ ok: true, ...result });
  } catch (err) {
    console.error('Demo ingest error:', err);
    return res.status(500).json({ error: 'Failed to create test snapshot' });
  }
});

app.use(express.static(path.join(__dirname, 'public')));

app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

const port = Number(process.env.PORT) || 8080;
const host = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';
app.listen(port, host, () => {
  console.log(`3TC Hub PS99 Trackstat listening on http://localhost:${port}`);
});
