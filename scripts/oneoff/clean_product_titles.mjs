import fs from 'fs';

const products = JSON.parse(fs.readFileSync('scripts/firestore_all_names.json', 'utf8'));

// Danh mục áp dụng: Điện thoại, Máy tính bảng, Laptop, PC nguyên bộ, Đồng hồ
// Các danh mục linh kiện (RAM, SSD, HDD, VGA, Pin dự phòng) thì giữ nguyên dung lượng vì đó là thông số của linh kiện lẻ.

const targetCategories = new Set([
  'dien-thoai',
  'may-tinh-bang',
  'laptop',
  'pc-nguyen-bo',
  'dong-ho-thong-minh',
]);

function cleanTitle(id, name, cat) {
  let cleaned = name;

  // 1. Với điện thoại, máy tính bảng: bỏ dung lượng ở cuối (vd: " 128GB", " 256GB", " 512GB", " 64GB", " 1TB")
  if (cat === 'dien-thoai' || cat === 'may-tinh-bang') {
    cleaned = cleaned.replace(/\s+\d+\s*(?:GB|TB|gb|tb)\b/gi, '');
  }

  // 2. Với Laptop: bỏ dung lượng ở cuối (vd: "MacBook Air 13-inch M2 256GB" -> "MacBook Air 13-inch M2", "MacBook Pro 14\" M3 512GB" -> "MacBook Pro 14\" M3")
  if (cat === 'laptop') {
    cleaned = cleaned.replace(/\s+\d+\s*(?:GB|TB|gb|tb)\b/gi, '');
  }

  // 3. Với PC nguyên bộ: bỏ phần "(8GB / 256GB)", " / 16GB / 512GB", " / 32GB / 1TB"
  if (cat === 'pc-nguyen-bo') {
    cleaned = cleaned.replace(/\s*\(\s*\d+GB\s*\/\s*\d+(?:GB|TB)\s*\)/gi, '');
    cleaned = cleaned.replace(/\s*\/\s*\d+GB\s*\/\s*\d+(?:GB|TB)/gi, '');
    cleaned = cleaned.replace(/\s*\/\s*\d+GB\b/gi, '');
    cleaned = cleaned.replace(/\s*\/\s*\d+(?:GB|TB)\b/gi, '');
  }

  // 4. Bỏ các màu sắc bị gài vào tiêu đề (nếu có ở cuối hoặc dạng " - Màu ...")
  cleaned = cleaned.replace(/\s*-\s*(?:Màu\s*)?(?:Đen|Trắng|Xanh|Đỏ|Vàng|Tím|Titan|Bạc|Xám|Hồng)\b/gi, '');

  // 5. Chuẩn hoá khoảng trắng
  cleaned = cleaned.replace(/\s{2,}/g, ' ').trim();

  return cleaned;
}

const renames = [];
for (const p of products) {
  const newName = cleanTitle(p.id, p.name, p.cat);
  if (newName !== p.name) {
    renames.push({
      id: p.id,
      cat: p.cat,
      oldName: p.name,
      newName: newName,
    });
  }
}

console.log(`Total products to rename: ${renames.length}`);
renames.forEach(r => {
  console.log(`[${r.id}] (${r.cat}):\n   "${r.oldName}" -> "${r.newName}"`);
});

fs.writeFileSync('scripts/proposed_renames.json', JSON.stringify(renames, null, 2));
