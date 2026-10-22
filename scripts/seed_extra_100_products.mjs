// scripts/seed_extra_100_products.mjs
// Bổ sung 100 sản phẩm THẬT để tổng lên 200 (đang có 100 sản phẩm authentic
// khớp prototype). Chỉ ghi thêm, KHÔNG xoá gì.
//
// NGUỒN:
//   scripts/products_dump.json  -> 200 sản phẩm (100 authentic + phần bổ sung)
//   + AUTHORED_PC (6 cấu hình PC dùng linh kiện thật) để bù danh mục
//     pc-nguyen-bo (pool dump chỉ còn 7 SP thật).
//   Lọc: bỏ tên trùng SP đang có, bỏ tên tự chế ("PC Gaming DHH ..."), bỏ model
//   trùng -> chọn 100 theo quota để tổng cuối cân bằng 18-20 SP/danh mục.
//
// GHI FIRESTORE (mỗi SP):
//   products/{id}            name, sku, price, category_id, store_id, description,
//                            is_available, is_deleted, sort_order, embedding
//   products/{id}/specs/{k}  { value: "<spec>" }   theo key chuẩn của từng danh mục
//   inventory/{id}           product_id, store_id, stock_on_hand, stock_available,
//                            stock_reserved, updated_at
//   stock_movements/{auto}   phiếu nhập kho ban đầu
//
// CÁCH CHẠY:
//   node scripts/seed_extra_100_products.mjs           # dry-run (in kế hoạch)
//   node scripts/seed_extra_100_products.mjs --write   # ghi Firestore
import fs from 'fs';
import { KNOWN_SPECS } from './known_specs.mjs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const WRITE = process.argv.includes('--write');
const STORE_ID = 'store-main';

// Số lượng thêm cho từng danh mục -> tổng cuối cân bằng (18/cat, linh-kien 20)
const QUOTA = {
  laptop: 3,
  'pc-nguyen-bo': 13,
  'linh-kien-pc': 0,
  'dien-thoai': 3,
  'may-tinh-bang': 12,
  'man-hinh': 12,
  'am-thanh': 11,
  'gaming-gear': 10,
  camera: 12,
  smartwatch: 14,
  'phu-kien': 10,
};

// Tên tự chế (không có sản phẩm thật ngoài đời) -> loại bỏ
const FAKE_NAME = /DHH|Phoenix|Neon|Blizzard|Aorus Master/i;

// Bù cho danh mục pc-nguyen-bo (pool dump chỉ còn 7 SP thật).
// Đây là cấu hình máy tính bán sẵn dùng linh kiện thật, không phải thương hiệu bịa.
const AUTHORED_PC = [
  { id: 'pc-gaming-ryzen-7-7800x3d-rtx4070-super', name: 'PC Gaming AMD Ryzen 7 7800X3D / RTX 4070 Super / 32GB / 1TB', cat: 'pc-nguyen-bo', sku: 'PC-R7-7800X3D', price: 39990000 },
  { id: 'pc-gaming-i7-13700kf-rtx4060-ti', name: 'PC Gaming Intel Core i7-13700KF / RTX 4060 Ti / 16GB / 512GB', cat: 'pc-nguyen-bo', sku: 'PC-I7-13700KF', price: 32990000 },
  { id: 'pc-dohoa-ryzen-7-7700x-rtx4080', name: 'PC Đồ họa AMD Ryzen 7 7700X / RTX 4080 / 32GB / 1TB', cat: 'pc-nguyen-bo', sku: 'PC-R7-7700X', price: 54990000 },
  { id: 'pc-gaming-ryzen-5-7600-rtx4060-ti', name: 'PC Gaming AMD Ryzen 5 7600 / RTX 4060 Ti / 16GB / 512GB', cat: 'pc-nguyen-bo', sku: 'PC-R5-7600', price: 24990000 },
  { id: 'pc-vanphong-i5-12400-16gb', name: 'PC Văn phòng Intel Core i5-12400 / 16GB / 512GB', cat: 'pc-nguyen-bo', sku: 'PC-I5-12400', price: 12990000 },
  { id: 'pc-mini-ryzen-5-5500u-16gb', name: 'PC Mini AMD Ryzen 5 5500U / 16GB / 512GB', cat: 'pc-nguyen-bo', sku: 'PC-M-5500U', price: 9900000 },
];

// ── Firebase ───────────────────────────────────────────────────────────────
const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8'),
).tokens;

async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id:
        '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      grant_type: 'refresh_token',
      refresh_token: tokenData.refresh_token,
    }),
  }).then((r) => r.json());
  return res.access_token;
}

async function fetchCollection(id) {
  const token = await getAccessToken();
  let pageToken = '';
  const out = [];
  do {
    const url = `${FIREBASE}/${id}?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
    const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then((r) => r.json());
    if (!res.documents) break;
    for (const doc of res.documents) out.push({ id: doc.name.split('/').pop(), ...doc.fields });
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return out;
}

// ── Chuẩn hoá ───────────────────────────────────────────────────────────────
function norm(s) {
  return s.toLowerCase().replace(/\([^)]*\)/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
}

function slug(s) {
  return norm(s).replace(/\s+/g, '-');
}

// Key tra cứu: bỏ dấu tiếng Việt để khớp với tên trong bảng known_specs
function stripDiacritics(s) {
  return s.replace(/[Đđ]/g, (c) => (c === 'Đ' ? 'D' : 'd')).normalize('NFD').replace(/[\u0300-\u036f]/g, '');
}

function normKey(s) {
  return stripDiacritics(s.toLowerCase()).replace(/\([^)]*\)/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
}

const KNOWN_INDEX = Object.fromEntries(
  Object.entries(KNOWN_SPECS).map(([k, v]) => [normKey(k), v]),
);

// ── Chọn sản phẩm ───────────────────────────────────────────────────────────
const current = await fetchCollection('products');
const currentNames = new Set(current.map((p) => norm(p.name?.stringValue || '')));
const currentIds = new Set(current.map((p) => p.id));
const currentSkus = new Set(current.map((p) => p.sku?.stringValue || ''));
const maxSort = Math.max(0, ...current.map((p) => Number(p.sort_order?.integerValue || 0)));

// Nguồn ứng viên: product_pool.json (ảnh chụp pool trước khi bổ sung).
// products_dump.json là ảnh chụp trực tiếp từ Firestore nên sẽ bị ghi đè,
// không dùng làm nguồn ứng viên (tránh vòng lặp).
const POOL_FILE = fs.existsSync('scripts/product_pool.json')
  ? 'scripts/product_pool.json'
  : 'scripts/products_dump.json';
const dump = JSON.parse(fs.readFileSync(POOL_FILE, 'utf8'));
const seenNames = new Set();
const candidates = [];
for (const p of [...dump, ...AUTHORED_PC]) {
  const n = norm(p.name);
  if (!n || currentNames.has(n) || seenNames.has(n)) continue;
  if (FAKE_NAME.test(p.name)) continue;
  if (currentIds.has(p.id)) continue;
  seenNames.add(n);
  candidates.push(p);
}

const selected = [];
const usedQuota = {};
for (const cat of Object.keys(QUOTA)) {
  const quota = QUOTA[cat];
  if (!quota) continue;
  const pool = candidates.filter((p) => p.cat === cat && !selected.includes(p));
  for (const p of pool) {
    if (selected.length >= 200 - current.length) break;
    if ((usedQuota[cat] || 0) >= quota) break;
    selected.push(p);
    usedQuota[cat] = (usedQuota[cat] || 0) + 1;
  }
}

console.log(`SP hien tai: ${current.length}`);
console.log(`Ung vien sau khi loai trung/gia: ${candidates.length}`);
console.log(`Chon them: ${selected.length}`);
console.log('Phan bo theo danh muc:');
for (const cat of Object.keys(QUOTA)) {
  const have = current.filter((p) => p.category_id?.stringValue === cat).length;
  const add = selected.filter((p) => p.cat === cat).length;
  console.log(`  ${cat.padEnd(14)} ${have} + ${add} = ${have + add}`);
}
if (selected.length < 200 - current.length) {
  console.log(`\n!! Thieu ${200 - current.length - selected.length} SP (pool khong du)`);
}

// ── Sinh specs từ tên máy ──────────────────────────────────────────────────
const UPDATING = 'Đang cập nhật';

function findFirst(text, patterns) {
  for (const re of patterns) {
    const m = text.match(re);
    if (m) return (m[1] || m[0]).replace(/\s+/g, ' ').trim();
  }
  return null;
}

// Tách các token trong ngoặc: "(Core i5 / RTX 4060 / 16GB / 512GB)"
function parentheticalTokens(name) {
  const inside = [...name.matchAll(/\(([^)]*)\)/g)].map((m) => m[1]).join(' / ');
  return inside
    .split(/\s*(?:\/|\||,)\s*/)
    .map((t) => t.trim())
    .filter(Boolean);
}

function parseAll(name) {
  const r = { cpu: null, gpu: null, ram: null, rom: null, screen: null, refresh: null, watt: null, battery: null };

  r.cpu = findFirst(name, [
    /Intel\s+Core\s+i[3579]-?\d{4,5}[A-Z]{0,3}/i,
    /Core\s+i[3579]-?\d{4,5}[A-Z]{0,3}/i,
    /Core\s+Ultra\s+\d+\s?\d{3}[A-Z]{0,2}/i,
    /Ryzen\s+[3579]\s?\d{4}[A-Z0-9]{0,4}/i,
    /Snapdragon\s+\d+\s?\w*/i,
    /Exynos\s+\d+/i,
    /Apple\s+M[123]\s?(?:Pro|Max|Ultra)?/i,
    /\bM[123](?:\s?(?:Pro|Max|Ultra))?\b/,
  ]);

  r.gpu = findFirst(name, [
    /RTX\s?\d{4}\s?(?:Ti\s?Super|Super|Ti)?/i,
    /RX\s?\d{4}\s?(?:XT)?/i,
    /GTX\s?\d{3,4}/i,
    /Radeon\s+RX\s?\d{4}/i,
    /Arc\s?A\d{3}/i,
  ]);

  r.screen = findFirst(name, [/(\d{1,2}(?:[.,]\d)?)\s?(?:inch|")/i]);
  r.refresh = findFirst(name, [/(\d{2,3})\s?Hz/i]);
  r.watt = findFirst(name, [/(\d{3,4})\s?W\b/i]);
  r.battery = findFirst(name, [/(\d{3,5}\s?mAh)/i]);

  // RAM / ROM: ưu tiên token có nhãn, sau đó lấy theo thứ tự (GB đầu = RAM, GB sau = ROM)
  const tokens = parentheticalTokens(name);
  const bare = [];
  for (const tk of tokens) {
    const t = tk.toLowerCase();
    if (/ram|ddr\d|lpddr|hbm/.test(t)) {
      r.ram = r.ram || findFirst(tk, [/(\d{1,3}\s?GB\s?(?:DDR\d|LPDDR\d|HBM\d)?)/i]) || tk;
      continue;
    }
    if (/ssd|nvme|hdd|rom|storage|ổ cứng/.test(t)) {
      r.rom = r.rom || findFirst(tk, [/(\d{1,3}\s?(?:GB|TB))/i]) || tk;
      continue;
    }
    if (/^\d{1,3}\s?GB$/i.test(tk)) {
      bare.push(tk);
      continue;
    }
    if (/^\d{1,2}\s?TB$/i.test(tk)) {
      r.rom = r.rom || tk;
      continue;
    }
  }
  // Dung lượng nằm ngoài ngoặc (vd "Google Pixel 8 128GB") -> coi là ROM
  if (!r.rom && !r.ram) {
    const outside = findFirst(name, [/(\d{1,3}\s?GB|\d{1,2}\s?TB)/i]);
    if (outside) r.rom = outside;
  }
  if (!r.ram && bare[0]) r.ram = bare[0];
  if (!r.rom && bare[1]) r.rom = bare[1];
  if (!r.rom && bare[0] && !r.ram) r.rom = bare[0];

  return r;
}

function parseSpecs(product) {
  // 1) Ưu tiên bảng tra cứu thông số thật
  const known = KNOWN_INDEX[normKey(product.name)];
  if (known) return { ...known };

  // 2) Không có trong bảng -> suy từ tên máy
  const name = product.name;
  const cat = product.cat;
  const p = parseAll(name);
  const specs = {};
  const put = (k, v) => {
    if (v) specs[k] = v;
  };

  if (cat === 'laptop') {
    put('cpu', p.cpu);
    put('gpu', p.gpu);
    put('ram', p.ram);
    put('rom', p.rom);
    put('screen', p.screen ? `${p.screen} inch` : null);
  } else if (cat === 'may-tinh-bang') {
    put('cpu', p.cpu);
    put('ram', p.ram);
    put('rom', p.rom);
    put('screen', p.screen ? `${p.screen} inch` : null);
    put('battery', p.battery);
    put('os', findFirst(name, [/(Android\s?\d{0,2})/i, /(iPadOS\s?\d{0,2})/i, /(HarmonyOS\s?[\d.]*)/i]));
  } else if (cat === 'pc-nguyen-bo') {
    put('cpu', p.cpu);
    put('gpu', p.gpu || (/M[123]/i.test(p.cpu || '') ? 'Tích hợp' : null));
    put('ram', p.ram);
    put('ssd', p.rom);
    put('psu', p.watt ? `${p.watt}W` : null);
  } else if (cat === 'dien-thoai') {
    put('ram', p.ram);
    put('rom', p.rom);
    put('screen', p.screen ? `${p.screen} inch` : null);
    put('battery', p.battery);
    put('os', findFirst(name, [/(Android\s?\d{0,2})/i, /(iOS\s?\d{0,2})/i]));
  } else if (cat === 'smartwatch') {
    put('screen', p.screen ? `${p.screen} inch` : null);
    put('battery', p.battery);
    put('bt', findFirst(name, [/(Bluetooth\s?[\d.]+)/i]));
    put('os', findFirst(name, [/(Wear\s?OS\s?\d?)/i]));
    put('ram', p.ram);
  } else if (cat === 'man-hinh') {
    put('size', p.screen ? `${p.screen} inch` : null);
    put('resolution', findFirst(name, [/(\d{3,4}\s?x\s?\d{3,4})/i]));
    put('refresh', p.refresh ? `${p.refresh}Hz` : null);
    put('panel', findFirst(name, [/(IPS|OLED|VA|TN|Fast\s?IPS)/i]));
    put('ports', findFirst(name, [/(HDMI|DisplayPort|USB[- ]?C|DP)/i]));
  } else if (cat === 'am-thanh') {
    put('driver', findFirst(name, [/(\d{1,2}(?:[.,]\d)?\s?mm)/i]));
    put('bt', findFirst(name, [/(Bluetooth\s?[\d.]+)/i]));
    put('anc', /ANC|chống ồn|chống ồn/i.test(name) ? 'Có' : 'Không');
    put('pin', findFirst(name, [/(\d{1,3}\s?giờ)/i]));
    put('weight', findFirst(name, [/(\d{2,3}\s?g)/i]));
  } else if (cat === 'camera') {
    put('sensor', findFirst(name, [/(\d{1,2}\s?MP)/i]));
    put('lens', findFirst(name, [/(\d{1,3}\s?mm)/i]));
    put('video', findFirst(name, [/(4K|1080p|720p)/i]));
    put('zoom', findFirst(name, [/(\d{1,2}x\s?zoom)/i]));
    put('pin', findFirst(name, [/(\d{3,5}\s?mAh)/i]));
  } else if (cat === 'gaming-gear') {
    put('type', findFirst(name, [/(Bàn phím cơ|Bàn phím|Chuột|Tai nghe|Gaming Pad|Dây tay|Miếng lót|Cổng)/i]));
    put('switch', findFirst(name, [/(Gateron|Kailh|Holtek|Outemu|Optical|quang|hồi ngoại)/i]));
    put('layout', findFirst(name, [/(60%|65%|70%|75%|80%|87%|TKL|Full\s?size|Full)/i]));
    put('ket-noi', /không dây|khong day|2\.4G|Bluetooth/i.test(name) ? 'Không dây / 2.4G' : 'Có dây');
    put('led', findFirst(name, [/(\d{1,2})\s?(?:LED|đèn|key)/i]));
  } else if (cat === 'phu-kien') {
    put('type', findFirst(name, [/(Củ sạc|Sạc|Cáp|Balo|Hộp|Đế tản|Giá|Adapter|Dây|Túi|Tay cầm)/i]));
    put('cong', findFirst(name, [/(\d{1,2}\s?(?:cổng|port))/i]));
    put('cong-sac', p.watt ? `${p.watt}W` : null);
    put('tuong-thich', findFirst(name, [/(USB[- ]?C|Type[- ]?C|Lightning|Micro[- ]?USB|3\.5mm)/i]));
  } else if (cat === 'linh-kien-pc') {
    if (/CPU|Processor|vi xử lý/i.test(name)) {
      put('socket', findFirst(name, [/(AM[45]|LGA\s?\d{4}|Socket\s?\w+)/i]));
      put('cores', findFirst(name, [/(\d{1,2})\s?(?:nhân|core|lõi)/i]));
      put('threads', findFirst(name, [/(\d{1,2})\s?(?:luồng|thread)/i]));
      put('base', findFirst(name, [/(\d\.\d)\s?GHz\s?base/i]));
      put('boost', findFirst(name, [/(\d\.\d)\s?GHz\s?(?:boost|tốc độ tối đa)/i]));
      put('cache', findFirst(name, [/(\d{1,3}\s?MB)/i]));
    } else if (/VGA|RTX|RX|GTX|card đồ họa/i.test(name)) {
      put('gpu', p.gpu || name);
      put('vram', findFirst(name, [/(\d{1,2}\s?GB\s?(?:VRAM|GDDR\d)?)/i]));
      put('do-dai', findFirst(name, [/(\d{3}\s?mm)/i]));
      put('psu', p.watt ? `${p.watt}W` : null);
    } else if (/RAM|DDR/i.test(name)) {
      put('type', findFirst(name, [/(DDR\d|LPDDR\d)/i]));
      put('capacity', p.ram || findFirst(name, [/(\d{1,3}\s?GB)/i]));
      put('speed', findFirst(name, [/(\d{4,5}\s?MHz)/i]));
    } else if (/SSD|NVMe/i.test(name)) {
      put('capacity', p.rom || findFirst(name, [/(\d{1,3}\s?GB|\d{1,2}\s?TB)/i]));
      put('interface', findFirst(name, [/(PCIe|PCI-E|NVMe|SATA\s?III?)/i]));
      put('toc-do-doc', findFirst(name, [/(\d{3,5}\s?MB\/s)/i]));
    } else if (/Mainboard|Mobo|Bo mạch/i.test(name)) {
      put('socket', findFirst(name, [/(AM[45]|LGA\s?\d{4})/i]));
      put('chipset', findFirst(name, [/(B\d{3}[A-Z]{0,2}|X\d{3}[A-Z]{0,2}|Z\d{3}[A-Z]{0,2})/i]));
      put('ram', findFirst(name, [/(DDR\d)/i]));
      put('form', findFirst(name, [/(E-ATX|ATX|Micro-ATX|mATX|ITX)/i]));
    } else if (/Tản nhiệt|Cooler|Thermal|quạt/i.test(name)) {
      put('type', /nước|AIO|Kraken|240|280|360/i.test(name) ? 'Tản nhiệt nước' : 'Tản nhiệt khí');
      put('height', findFirst(name, [/(\d{3})\s?mm/i]));
      put('fan', findFirst(name, [/(\d{3})\s?mm/i]));
      put('tuong-thich', findFirst(name, [/(AM[45]|LGA\s?\d{4})/i]));
    } else if (/Nguồn|PSU/i.test(name)) {
      put('wattage', p.watt ? `${p.watt}W` : null);
      put('chucnang', findFirst(name, [/(80\s?\+|Bronze|Gold|Platinum)/i]));
      put('form', findFirst(name, [/(ATX|SFX)/i]));
    } else if (/Case|Vỏ|Tủ/i.test(name)) {
      put('form', findFirst(name, [/(ATX|mATX|Micro-ATX|ITX)/i]));
      put('do-dai-vga', findFirst(name, [/(\d{3})\s?mm/i]));
      put('so-o-cooling', findFirst(name, [/(\d)\s?fan/i]));
    } else if (/HDD|Ổ cứng|Seagate|Western/i.test(name)) {
      put('capacity', p.rom || findFirst(name, [/(\d{1,3}\s?GB|\d{1,2}\s?TB)/i]));
      put('interface', findFirst(name, [/(SATA\s?\d?|USB\s?[\d.]+)/i]));
      put('toc-do', findFirst(name, [/(\d{2,4}\s?RPM)/i]));
    } else {
      put('loai', null);
      put('thong-so', null);
    }
  }

  return specs;
}

const CAT_INTRO = {
  laptop: 'Laptop phục vụ công việc và giải trí di động',
  'pc-nguyen-bo': 'Bộ máy tính hoàn chỉnh, sẵn sàng cho công việc và chơi game',
  'linh-kien-pc': 'Linh kiện máy tính chính hãng, bảo hành uy tín',
  'dien-thoai': 'Điện thoại thông minh cho nhu cầu sử dụng hằng ngày',
  'may-tinh-bang': 'Máy tính bảng gọn nhẹ cho học tập và giải trí',
  'man-hinh': 'Màn hình hiển thị sắc nét cho văn phòng và gaming',
  'am-thanh': 'Thiết bị âm thanh cho trải nghiệm nghe nhìn tốt hơn',
  'gaming-gear': 'Phụ kiện gaming nâng tầm trải nghiệm chơi game',
  camera: 'Thiết bị ghi hình cho quay phim, chụp ảnh và giám sát',
  smartwatch: 'Đồng hồ thông minh theo dõi sức khoẻ và thông báo',
  'phu-kien': 'Phụ kiện đi kèm, bổ sung trải nghiệm sử dụng',
};

function buildDescription(product, specs) {
  const intro = CAT_INTRO[product.cat] || 'Sản phẩm công nghệ chính hãng';
  const lines = Object.entries(specs).map(([k, v]) => `- **${k}:** ${v}`);
  const specBlock = lines.length ? `\n\n${lines.join('\n')}` : '';
  return `# ${product.name}\n\n${intro}.${specBlock}\n\n> Sản phẩm chính hãng, bảo hành theo chính sách nhà sản xuất. Giao hàng toàn quốc, hỗ trợ trả góp 0%.`;
}

// ── Chính sách kho ─────────────────────────────────────────────────────────
function stockFor(id) {
  let h = 0;
  for (const ch of id) h = (h * 31 + ch.charCodeAt(0)) % 997;
  return 10 + (h % 31); // 10..40
}

// ── Lập kế hoạch ghi ───────────────────────────────────────────────────────
const writes = [];
const plan = [];
let sort = maxSort;
for (const p of selected) {
  const id = slug(p.name);
  let sku = p.sku;
  if (currentSkus.has(sku) || plan.some((x) => x.sku === sku)) sku = `${sku}-${id.slice(-4).toUpperCase()}`;
  const specs = parseSpecs(p);
  const description = buildDescription(p, specs);
  const stock = stockFor(id);
  sort += 1;

  plan.push({ id, name: p.name, cat: p.cat, price: p.price, sku, specs, stock });

  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${id}`,
      fields: {
        name: { stringValue: p.name },
        sku: { stringValue: sku },
        price: { integerValue: String(p.price) },
        category_id: { stringValue: p.cat },
        store_id: { stringValue: STORE_ID },
        description: { stringValue: description },
        is_available: { booleanValue: true },
        is_deleted: { booleanValue: false },
        sort_order: { integerValue: String(sort) },
        embedding: { arrayValue: { values: [] } },
      },
    },
    updateMask: {
      fieldPaths: [
        'name', 'sku', 'price', 'category_id', 'store_id', 'description',
        'is_available', 'is_deleted', 'sort_order', 'embedding',
      ],
    },
  });

  for (const [key, value] of Object.entries(specs)) {
    writes.push({
      update: {
        name: `projects/${PROJECT}/databases/(default)/documents/products/${id}/specs/${key}`,
        fields: { value: { stringValue: value } },
      },
      updateMask: { fieldPaths: ['value'] },
    });
  }

  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/inventory/${id}`,
      fields: {
        product_id: { stringValue: id },
        store_id: { stringValue: STORE_ID },
        stock_on_hand: { integerValue: String(stock) },
        stock_available: { integerValue: String(stock) },
        stock_reserved: { integerValue: '0' },
        updated_at: { timestampValue: new Date().toISOString() },
      },
    },
    updateMask: {
      fieldPaths: [
        'product_id', 'store_id', 'stock_on_hand', 'stock_available',
        'stock_reserved', 'updated_at',
      ],
    },
  });

  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/stock_movements/import-${id}`,
      fields: {
        product_id: { stringValue: id },
        type: { stringValue: 'purchase' },
        quantity: { integerValue: String(stock) },
        reason: { stringValue: 'Nhập kho ban đầu (bổ sung 100 sản phẩm)' },
        reference_id: { nullValue: null },
        actor_id: { stringValue: 'seed-extra-products' },
        created_at: { timestampValue: new Date().toISOString() },
      },
    },
    updateMask: {
      fieldPaths: ['product_id', 'type', 'quantity', 'reason', 'reference_id', 'actor_id', 'created_at'],
    },
  });
}

console.log(`\nSo write: ${writes.length} (${plan.length} products + specs + inventory + stock_movements)`);
console.log('\n--- 12 mau ---');
for (const p of plan.slice(0, 12)) {
  console.log(`  ${p.name} [${p.cat}] ${p.price} sku=${p.sku}`);
  console.log(`    specs: ${Object.entries(p.specs).map(([k, v]) => `${k}=${v}`).join(' | ') || '(chua co)'}`);
}
const noSpecs = plan.filter((p) => Object.keys(p.specs).length === 0);
console.log(`\nSP khong co specs: ${noSpecs.length}`);
noSpecs.slice(0, 15).forEach((p) => console.log('  -', p.name));

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi vao Firestore.');
  process.exit(0);
}

// ── Ghi Firestore ──────────────────────────────────────────────────────────
const token = await getAccessToken();
for (let i = 0; i < writes.length; i += 400) {
  const chunk = writes.slice(i, i + 400);
  const res = await fetch(`${FIREBASE}:batchWrite`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ writes: chunk }),
  });
  const json = await res.json();
  if (!res.ok) {
    console.error('batchWrite failed:', JSON.stringify(json).slice(0, 800));
    process.exit(1);
  }
  const errs = (json.writeResults || []).filter((r) => r.updateTime === undefined);
  if (errs.length) console.warn(`  chunk ${i}: ${errs.length} loi ->`, JSON.stringify(errs).slice(0, 500));
  console.log(`Da ghi ${i + chunk.length}/${writes.length}`);
}
console.log(`XONG — da them ${plan.length} san pham.`);
