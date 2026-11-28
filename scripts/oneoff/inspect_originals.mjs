import fs from 'fs';

const prods = JSON.parse(fs.readFileSync('scripts/current_200_products.json', 'utf8'));
console.log('Total products:', prods.length);

const assetFiles = new Set(fs.readdirSync('c:/code/đồ án/prototype/assets'));

// Check how many of the 100 original prototype products exist in the current 200
const original100Slugs = fs.readdirSync('c:/code/đồ án/prototype/assets')
  .filter(f => f.endsWith('.jpg'))
  .map(f => f.replace('.jpg', ''));

console.log('Original 100 slugs count:', original100Slugs.length);

const currentIds = new Set(prods.map(p => p.id));
const existingOriginals = original100Slugs.filter(s => currentIds.has(s));
console.log('Originals already in current 200:', existingOriginals.length);

const missingOriginals = original100Slugs.filter(s => !currentIds.has(s));
console.log('Originals NOT in current 200 (were deleted or omitted):', missingOriginals.length);
console.log('Missing originals sample:', missingOriginals.slice(0, 10));
