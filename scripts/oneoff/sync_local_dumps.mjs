import fs from 'fs';

const renames = JSON.parse(fs.readFileSync('scripts/proposed_renames.json', 'utf8'));
const map = new Map(renames.map(r => [r.id, r.newName]));

function updateDumpFile(path) {
  if (!fs.existsSync(path)) return;
  const data = JSON.parse(fs.readFileSync(path, 'utf8'));
  let updatedCount = 0;
  if (Array.isArray(data)) {
    for (const item of data) {
      if (item.id && map.has(item.id)) {
        item.name = map.get(item.id);
        updatedCount++;
      }
    }
  } else if (typeof data === 'object') {
    for (const [id, item] of Object.entries(data)) {
      if (map.has(id)) {
        item.name = map.get(id);
        updatedCount++;
      }
    }
  }
  fs.writeFileSync(path, JSON.stringify(data, null, 2));
  console.log(`Updated ${updatedCount} entries in ${path}`);
}

updateDumpFile('scripts/products_dump.json');
updateDumpFile('scripts/current_firestore_200.json');
