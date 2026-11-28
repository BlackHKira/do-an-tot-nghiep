import fs from 'fs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;

const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')
).tokens;

async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id: '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      grant_type: 'refresh_token',
      refresh_token: tokenData.refresh_token,
    }),
  }).then(r => r.json());
  return res.access_token;
}

const token = await getAccessToken();
const renames = JSON.parse(fs.readFileSync('scripts/proposed_renames.json', 'utf8'));

console.log(`Applying ${renames.length} name updates to Firestore...`);

// Chia thành chunks 20 items per commit
function chunkArray(arr, size) {
  const chunks = [];
  for (let i = 0; i < arr.length; i += size) {
    chunks.push(arr.slice(i, i + size));
  }
  return chunks;
}

const chunks = chunkArray(renames, 20);

for (let c = 0; c < chunks.length; c++) {
  const chunk = chunks[c];
  const writes = chunk.map(r => ({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${r.id}`,
      fields: {
        name: { stringValue: r.newName },
      },
    },
    updateMask: { fieldPaths: ['name'] },
  }));

  const resp = await fetch(`${FIREBASE}:commit`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: 'Bearer ' + token,
    },
    body: JSON.stringify({ writes }),
  });

  if (!resp.ok) {
    console.error(`Chunk ${c + 1} failed:`, await resp.text());
    process.exit(1);
  }
  console.log(`  ✓ Updated chunk ${c + 1}/${chunks.length} (${chunk.length} items)`);
}

console.log('All product names successfully updated in Firestore!');
