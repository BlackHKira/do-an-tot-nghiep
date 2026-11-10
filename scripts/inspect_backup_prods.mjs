import fs from 'fs';

const backup = JSON.parse(fs.readFileSync('c:/code/firestore_backup_hddshop-bea07_2026-09-29T07-34-15-314Z.json', 'utf8'));
const prods = backup.firestore.products;

const byCat = {};
for (const [id, p] of Object.entries(prods)) {
  const cat = p.category_id || 'unknown';
  if (!byCat[cat]) byCat[cat] = [];
  byCat[cat].push({ id, name: p.name, price: p.price });
}

console.log('Categories breakdown for the 100 authentic products:');
for (const [c, items] of Object.entries(byCat)) {
  console.log(`- ${c} (${items.length}):`);
  console.log('  ' + items.slice(0, 4).map(i => i.name).join(' | '));
}
