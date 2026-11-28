import fs from 'fs';

const prods = JSON.parse(fs.readFileSync('scripts/current_200_products.json', 'utf8'));
const assetFiles = new Set(fs.readdirSync('c:/code/đồ án/prototype/assets'));

const hasAsset = [];
const missingAsset = [];

for (const p of prods) {
  if (assetFiles.has(p.id + '.jpg')) {
    hasAsset.push(p);
  } else {
    missingAsset.push(p);
  }
}

console.log('Products WITH local asset:', hasAsset.length);
console.log('Products MISSING local asset:', missingAsset.length);

const missingByCat = {};
for (const p of missingAsset) {
  if (!missingByCat[p.cat]) missingByCat[p.cat] = [];
  missingByCat[p.cat].push(p.name);
}

for (const [c, names] of Object.entries(missingByCat)) {
  console.log(`\n=== ${c} (${names.length}) ===`);
  console.log(names.join(' | '));
}
