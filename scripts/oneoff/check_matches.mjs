import fs from 'fs';

const prods = JSON.parse(fs.readFileSync('scripts/current_200_products.json', 'utf8'));
const assetFiles = fs.readdirSync('c:/code/đồ án/prototype/assets').filter(f => f.endsWith('.jpg'));
const assetSlugs = new Set(assetFiles.map(f => f.replace('.jpg', '')));

const matched = [];
const unmatched = [];

for (const p of prods) {
  if (assetSlugs.has(p.id)) {
    matched.push(p);
  } else {
    unmatched.push(p);
  }
}

console.log('Total products in DB:', prods.length);
console.log('Matched with prototype assets:', matched.length);
console.log('Unmatched products:', unmatched.length);
console.log('Sample unmatched:', unmatched.slice(0, 10).map(p => p.name));
