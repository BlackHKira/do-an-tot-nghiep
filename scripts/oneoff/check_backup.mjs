import fs from 'fs';

const backup = JSON.parse(fs.readFileSync('c:/code/firestore_backup_hddshop-bea07_2026-09-29T07-34-15-314Z.json', 'utf8'));
const prods = backup.firestore.products;
const assetFiles = fs.readdirSync('c:/code/đồ án/prototype/assets').filter(f => f.endsWith('.jpg'));
const assetSlugs = new Set(assetFiles.map(f => f.replace('.jpg', '')));

const keys = Object.keys(prods);
console.log('Total products in backup:', keys.length);
let matched = 0;
for (const k of keys) {
  if (assetSlugs.has(k)) matched++;
}
console.log('Matched with asset files:', matched);
