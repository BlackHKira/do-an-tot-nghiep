import fs from 'fs';

const BACKUP_PATH = 'c:/code/firestore_backup_hddshop-bea07_2026-09-29T07-34-15-314Z.json';
const CURRENT_PRODUCTS_PATH = 'scripts/products_dump.json';

const backup = JSON.parse(fs.readFileSync(BACKUP_PATH, 'utf8'));
const backupProds = backup.firestore.products;

// Tạo imagePool từ 100 sản phẩm gốc chuẩn
const imagePool = {};
for (const [id, p] of Object.entries(backupProds)) {
  const cat = p.category_id;
  if (!cat || !p.image_data) continue;
  if (!imagePool[cat]) imagePool[cat] = [];
  imagePool[cat].push({
    id,
    name: p.name,
    imageData: p.image_data
  });
}

console.log('--- Image pool size per category ---');
for (const [c, list] of Object.entries(imagePool)) {
  console.log(`  ${c}: ${list.length} original authentic images`);
}

// Lấy danh sách 200 sản phẩm hiện tại trong Firestore
const currentProds = JSON.parse(fs.readFileSync(CURRENT_PRODUCTS_PATH, 'utf8'));
console.log(`\nTotal current products in Firestore: ${currentProds.length}`);

const plan = [];
let exactMatch = 0;
let poolAssigned = 0;

const catCounters = {};

for (const p of currentProds) {
  const cat = p.cat;
  catCounters[cat] = (catCounters[cat] || 0) + 1;
  const count = catCounters[cat];

  let img1 = '';
  let img2 = '';

  if (backupProds[p.id] && backupProds[p.id].image_data) {
    // 100% khớp 1:1 với sản phẩm gốc của backup
    img1 = backupProds[p.id].image_data;
    exactMatch++;
    // Ảnh 2: lấy ảnh tiếp theo trong pool của cùng danh mục để minh họa
    const poolList = imagePool[cat] || [];
    if (poolList.length > 1) {
      const other = poolList.find(x => x.id !== p.id) || poolList[0];
      img2 = other.imageData;
    } else {
      img2 = img1;
    }
  } else {
    // Sản phẩm bổ sung: gán ảnh đồ công nghệ thật từ category pool gốc (như generate_and_seed.js ban đầu)
    const poolList = imagePool[cat] || [];
    if (poolList.length > 0) {
      const idx1 = (count - 1) % poolList.length;
      const idx2 = count % poolList.length;
      img1 = poolList[idx1].imageData;
      img2 = poolList[idx2].imageData;
      poolAssigned++;
    }
  }

  plan.push({
    id: p.id,
    name: p.name,
    cat: p.cat,
    img1Length: img1.length,
    img2Length: img2.length,
    img1Head: img1.slice(0, 30),
    isExact: !!(backupProds[p.id]),
    img1,
    img2
  });
}

console.log(`\nPlan summary:`);
console.log(` - 1:1 Exact Authentic Matches: ${exactMatch}`);
console.log(` - Authentic Category Pool Matches: ${poolAssigned}`);
console.log(` - Total to restore: ${plan.length}`);

fs.writeFileSync('scripts/restore_plan_200.json', JSON.stringify(plan, null, 2), 'utf8');
console.log('Saved plan to scripts/restore_plan_200.json');
