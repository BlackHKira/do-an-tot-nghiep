import fs from 'fs';

const dump = JSON.parse(fs.readFileSync('scripts/products_dump.json', 'utf8'));
const assetFiles = fs.readdirSync('c:/code/đồ án/prototype/assets').filter(f => f.endsWith('.jpg'));
const assetSlugs = new Set(assetFiles.map(f => f.replace('.jpg', '')));

const inDump = dump.filter(p => assetSlugs.has(p.id));
console.log('Total in 500 dump:', dump.length);
console.log('Total prototype assets matching 500 dump:', inDump.length);
console.log('Total prototype assets:', assetFiles.length);
