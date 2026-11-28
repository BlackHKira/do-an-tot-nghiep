import fs from 'fs';

const prods = JSON.parse(fs.readFileSync('scripts/current_200_products.json', 'utf8'));
const assetFiles = new Set(fs.readdirSync('c:/code/đồ án/prototype/assets').filter(f => f.endsWith('.jpg')).map(f => f.replace('.jpg', '')));

const missing = prods.filter(p => !assetFiles.has(p.id));
console.log('Total missing from assets:', missing.length);

for (const p of missing) {
  console.log(`${p.id}: "${p.name}" (${p.cat})`);
}
