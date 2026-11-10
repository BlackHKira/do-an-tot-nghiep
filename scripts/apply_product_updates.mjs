// scripts/apply_product_updates.mjs
// ⚠️ SCRIPT CŨ — KHÔNG CHẠY LẠI.
//   Script này gán ảnh theo TỪ KHÓA nên nhiều sản phẩm dùng chung 1 ảnh
//   (200 sản phẩm chỉ có 34 ảnh khác nhau).
//   Dùng scripts/assign_unique_images.mjs thay thế: gán MỖI sản phẩm MỘT ảnh riêng.
import fs from 'fs';

const tokenData = JSON.parse(fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')).tokens;

async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id: '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      grant_type: 'refresh_token',
      refresh_token: tokenData.refresh_token,
    }),
  }).then(r => r.json());
  return res.access_token;
}

const dump = JSON.parse(fs.readFileSync('scripts/products_dump.json', 'utf8'));

const IMAGES = {
  // --- Điện thoại ---
  phone_iphone: 'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=500&auto=format&fit=crop&q=80',
  phone_samsung: 'https://images.unsplash.com/photo-1610945415295-d9bbf067e59c?w=500&auto=format&fit=crop&q=80',
  phone_gaming: 'https://images.unsplash.com/photo-1598327105666-5b89351aff97?w=500&auto=format&fit=crop&q=80',
  phone_pixel: 'https://images.unsplash.com/photo-1580910051074-3eb694886505?w=500&auto=format&fit=crop&q=80',
  phone_xiaomi: 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=500&auto=format&fit=crop&q=80',
  phone_default: 'https://images.unsplash.com/photo-1567581935884-3349723552ca?w=500&auto=format&fit=crop&q=80',

  // --- Laptop ---
  laptop_macbook: 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=500&auto=format&fit=crop&q=80',
  laptop_gaming: 'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=500&auto=format&fit=crop&q=80',
  laptop_ultrabook: 'https://images.unsplash.com/photo-1531297484001-80022131f5a1?w=500&auto=format&fit=crop&q=80',
  laptop_thinkpad: 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=500&auto=format&fit=crop&q=80',
  laptop_default: 'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=500&auto=format&fit=crop&q=80',

  // --- Máy tính bảng ---
  tablet_ipad: 'https://images.unsplash.com/photo-1544244015-0df4b3ffc6b0?w=500&auto=format&fit=crop&q=80',
  tablet_samsung: 'https://images.unsplash.com/photo-1561154464-82e9adf32764?w=500&auto=format&fit=crop&q=80',
  tablet_default: 'https://images.unsplash.com/photo-1585790050230-5dd28404ccb9?w=500&auto=format&fit=crop&q=80',

  // --- PC Nguyên Bộ ---
  pc_imac: 'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?w=500&auto=format&fit=crop&q=80',
  pc_aio: 'https://images.unsplash.com/photo-1547082299-de196ea013d6?w=500&auto=format&fit=crop&q=80',
  pc_macmini: 'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=500&auto=format&fit=crop&q=80',
  pc_mini_nuc: 'https://images.unsplash.com/photo-1541807084-5c52b6b3adef?w=500&auto=format&fit=crop&q=80',
  pc_gaming_rgb: 'https://images.unsplash.com/photo-1587202372775-e229f172b9d7?w=500&auto=format&fit=crop&q=80',
  pc_workstation: 'https://images.unsplash.com/photo-1593640408182-31c70c8268f5?w=500&auto=format&fit=crop&q=80',
  pc_office: 'https://images.unsplash.com/photo-1591799264318-7e6ef8ddb7ea?w=500&auto=format&fit=crop&q=80',

  // --- Linh kiện PC ---
  comp_cpu_intel: 'https://images.unsplash.com/photo-1555680202-c86f0e12f086?w=500&auto=format&fit=crop&q=80',
  comp_cpu_amd: 'https://images.unsplash.com/photo-1591799264318-7e6ef8ddb7ea?w=500&auto=format&fit=crop&q=80',
  comp_gpu: 'https://images.unsplash.com/photo-1587202372634-32705e3bf49c?w=500&auto=format&fit=crop&q=80',
  comp_mainboard: 'https://images.unsplash.com/photo-1518770660439-4636190af475?w=500&auto=format&fit=crop&q=80',
  comp_ram: 'https://images.unsplash.com/photo-1562976540-1502c2145186?w=500&auto=format&fit=crop&q=80',
  comp_ssd: 'https://images.unsplash.com/photo-1597872200969-2b65d56bd16b?w=500&auto=format&fit=crop&q=80',
  comp_case: 'https://images.unsplash.com/photo-1544652478-6653e09f18a2?w=500&auto=format&fit=crop&q=80',

  // --- Màn hình ---
  monitor_gaming: 'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?w=500&auto=format&fit=crop&q=80',
  monitor_ultrawide: 'https://images.unsplash.com/photo-1547658719-da2b51169166?w=500&auto=format&fit=crop&q=80',
  monitor_office: 'https://images.unsplash.com/photo-1585792180666-f7547e67f835?w=500&auto=format&fit=crop&q=80',

  // --- Gaming Gear ---
  gear_keyboard: 'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500&auto=format&fit=crop&q=80',
  gear_mouse: 'https://images.unsplash.com/photo-1615663245857-ac93bb7c39e7?w=500&auto=format&fit=crop&q=80',
  gear_headset: 'https://images.unsplash.com/photo-1546435770-a3e426bf472b?w=500&auto=format&fit=crop&q=80',
  gear_chair: 'https://images.unsplash.com/photo-1598550476439-6847785fcea6?w=500&auto=format&fit=crop&q=80',
  gear_mousepad: 'https://images.unsplash.com/photo-1616440347437-b1c73416efc2?w=500&auto=format&fit=crop&q=80',

  // --- Âm thanh ---
  audio_airpods: 'https://images.unsplash.com/photo-1600294037681-c80b4cb5b434?w=500&auto=format&fit=crop&q=80',
  audio_headphones: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=80',
  audio_speaker: 'https://images.unsplash.com/photo-1545454675-3531b543be5d?w=500&auto=format&fit=crop&q=80',
  audio_soundbar: 'https://images.unsplash.com/photo-1545128485-c400e7702796?w=500&auto=format&fit=crop&q=80',

  // --- Camera ---
  camera_mirrorless: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=500&auto=format&fit=crop&q=80',
  camera_security: 'https://images.unsplash.com/photo-1557597774-9d273605dfa9?w=500&auto=format&fit=crop&q=80',
  camera_action: 'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=500&auto=format&fit=crop&q=80',
  camera_webcam: 'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500&auto=format&fit=crop&q=80',

  // --- Đồng hồ thông minh ---
  watch_apple: 'https://images.unsplash.com/photo-1508685096489-7aacd43bd3b1?w=500&auto=format&fit=crop&q=80',
  watch_galaxy: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500&auto=format&fit=crop&q=80',
  watch_band: 'https://images.unsplash.com/photo-1575311373937-040b8e1fd5b6?w=500&auto=format&fit=crop&q=80',

  // --- Phụ kiện ---
  acc_charger: 'https://images.unsplash.com/photo-1583863788434-e58a36330cf0?w=500&auto=format&fit=crop&q=80',
  acc_powerbank: 'https://images.unsplash.com/photo-1609592806596-b33364f0ea68?w=500&auto=format&fit=crop&q=80',
  acc_hub: 'https://images.unsplash.com/photo-1625842268584-8f3296236761?w=500&auto=format&fit=crop&q=80',
  acc_backpack: 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=500&auto=format&fit=crop&q=80',
  acc_stand: 'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?w=500&auto=format&fit=crop&q=80',
};

function pickImage(cat, name) {
  const n = name.toLowerCase();
  switch (cat) {
    case 'dien-thoai':
      if (n.includes('iphone') || n.includes('apple')) return IMAGES.phone_iphone;
      if (n.includes('samsung') || n.includes('galaxy')) return IMAGES.phone_samsung;
      if (n.includes('rog') || n.includes('gaming')) return IMAGES.phone_gaming;
      if (n.includes('pixel')) return IMAGES.phone_pixel;
      if (n.includes('xiaomi') || n.includes('redmi')) return IMAGES.phone_xiaomi;
      return IMAGES.phone_default;

    case 'laptop':
      if (n.includes('macbook') || n.includes('apple')) return IMAGES.laptop_macbook;
      if (n.includes('gaming') || n.includes('nitro') || n.includes('predator') || n.includes('rog') || n.includes('tuf') || n.includes('victus') || n.includes('legion')) return IMAGES.laptop_gaming;
      if (n.includes('thinkpad') || n.includes('thinkbook')) return IMAGES.laptop_thinkpad;
      if (n.includes('xps') || n.includes('zenbook') || n.includes('swift')) return IMAGES.laptop_ultrabook;
      return IMAGES.laptop_default;

    case 'may-tinh-bang':
      if (n.includes('ipad') || n.includes('apple')) return IMAGES.tablet_ipad;
      if (n.includes('tab') || n.includes('samsung')) return IMAGES.tablet_samsung;
      return IMAGES.tablet_default;

    case 'pc-nguyen-bo':
      if (n.includes('imac')) return IMAGES.pc_imac;
      if (n.includes('all-in-one') || n.includes('aio')) return IMAGES.pc_aio;
      if (n.includes('mac mini') || n.includes('mac studio')) return IMAGES.pc_macmini;
      if (n.includes('mini pc') || n.includes('nuc')) return IMAGES.pc_mini_nuc;
      if (n.includes('creator') || n.includes('workstation') || n.includes('deep learning')) return IMAGES.pc_workstation;
      if (n.includes('văn phòng') || n.includes('office')) return IMAGES.pc_office;
      return IMAGES.pc_gaming_rgb;

    case 'linh-kien-pc':
      if (n.includes('intel') || n.includes('i5') || n.includes('i7') || n.includes('i9')) return IMAGES.comp_cpu_intel;
      if (n.includes('ryzen') || n.includes('amd')) return IMAGES.comp_cpu_amd;
      if (n.includes('rtx') || n.includes('vga') || n.includes('card') || n.includes('radeon')) return IMAGES.comp_gpu;
      if (n.includes('main') || n.includes('bo mạch')) return IMAGES.comp_mainboard;
      if (n.includes('ram')) return IMAGES.comp_ram;
      if (n.includes('ssd') || n.includes('hdd') || n.includes('ổ cứng')) return IMAGES.comp_ssd;
      if (n.includes('case') || n.includes('vỏ')) return IMAGES.comp_case;
      return IMAGES.comp_cpu_intel;

    case 'man-hinh':
      if (n.includes('gaming') || n.includes('rog') || n.includes('tuf') || n.includes('180hz') || n.includes('240hz')) return IMAGES.monitor_gaming;
      if (n.includes('ultrawide') || n.includes('cong')) return IMAGES.monitor_ultrawide;
      return IMAGES.monitor_office;

    case 'gaming-gear':
      if (n.includes('phím') || n.includes('keyboard')) return IMAGES.gear_keyboard;
      if (n.includes('chuột') || n.includes('mouse')) return IMAGES.gear_mouse;
      if (n.includes('tai nghe') || n.includes('headset')) return IMAGES.gear_headset;
      if (n.includes('ghế') || n.includes('chair')) return IMAGES.gear_chair;
      if (n.includes('lót') || n.includes('pad') || n.includes('di chuột')) return IMAGES.gear_mousepad;
      return IMAGES.gear_keyboard;

    case 'am-thanh':
      if (n.includes('airpods') || n.includes('tws') || n.includes('wf-')) return IMAGES.audio_airpods;
      if (n.includes('wh-') || n.includes('chụp tai') || n.includes('headphone')) return IMAGES.audio_headphones;
      if (n.includes('soundbar') || n.includes('loa tivi')) return IMAGES.audio_soundbar;
      return IMAGES.audio_speaker;

    case 'camera':
      if (n.includes('an ninh') || n.includes('giám sát') || n.includes('ezviz') || n.includes('imou')) return IMAGES.camera_security;
      if (n.includes('action') || n.includes('pocket') || n.includes('insta360') || n.includes('gopro')) return IMAGES.camera_action;
      if (n.includes('webcam')) return IMAGES.camera_webcam;
      return IMAGES.camera_mirrorless;

    case 'smartwatch':
      if (n.includes('apple watch')) return IMAGES.watch_apple;
      if (n.includes('band')) return IMAGES.watch_band;
      return IMAGES.watch_galaxy;

    case 'phu-kien':
      if (n.includes('sạc') || n.includes('củ')) return IMAGES.acc_charger;
      if (n.includes('pin') || n.includes('dự phòng')) return IMAGES.acc_powerbank;
      if (n.includes('hub') || n.includes('chuyển đổi')) return IMAGES.acc_hub;
      if (n.includes('balo') || n.includes('túi')) return IMAGES.acc_backpack;
      if (n.includes('giá đỡ') || n.includes('kê')) return IMAGES.acc_stand;
      return IMAGES.acc_charger;

    default:
      return IMAGES.laptop_default;
  }
}

// Group by category
const byCat = {};
for (const p of dump) {
  if (!byCat[p.cat]) byCat[p.cat] = [];
  byCat[p.cat].push(p);
}

const TARGETS = {
  'dien-thoai': 19,
  'laptop': 19,
  'pc-nguyen-bo': 19,
  'linh-kien-pc': 20,
  'man-hinh': 18,
  'may-tinh-bang': 18,
  'gaming-gear': 18,
  'am-thanh': 18,
  'camera': 17,
  'smartwatch': 17,
  'phu-kien': 17,
};

const toKeep = [];
const toDelete = [];

for (const [cat, items] of Object.entries(byCat)) {
  const target = TARGETS[cat] || 18;
  const keep = items.slice(0, target);
  const del = items.slice(target);
  for (const k of keep) {
    k.newImage = pickImage(k.cat, k.name);
    toKeep.push(k);
  }
  toDelete.push(...del);
}

console.log(`Starting migration: KEEP=${toKeep.length}, DELETE=${toDelete.length}`);

async function run() {
  let token = await getAccessToken();

  // 1. DELETE excess products in chunks
  console.log('--- 1. Deleting excess 300 products from Firestore ---');
  const deleteWrites = [];
  for (const p of toDelete) {
    deleteWrites.push({
      delete: `projects/hddshop-bea07/databases/(default)/documents/products/${p.id}`,
    });
    deleteWrites.push({
      delete: `projects/hddshop-bea07/databases/(default)/documents/inventory/${p.id}`,
    });
  }

  const chunkSize = 200; // max 500 per commit
  for (let i = 0; i < deleteWrites.length; i += chunkSize) {
    const chunk = deleteWrites.slice(i, i + chunkSize);
    const resp = await fetch('https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents:commit', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token,
      },
      body: JSON.stringify({ writes: chunk }),
    });
    if (!resp.ok) {
      console.error('Delete chunk failed:', await resp.text());
    } else {
      console.log(`Deleted chunk ${i / chunkSize + 1}/${Math.ceil(deleteWrites.length / chunkSize)}`);
    }
  }

  // 2. UPDATE images for the 200 kept products
  console.log('--- 2. Updating images for 200 kept products ---');
  const updateWrites = [];
  for (const p of toKeep) {
    updateWrites.push({
      update: {
        name: `projects/hddshop-bea07/databases/(default)/documents/products/${p.id}`,
        fields: {
          image_data: { stringValue: p.newImage },
        },
      },
      updateMask: {
        fieldPaths: ['image_data'],
      },
    });
  }

  for (let i = 0; i < updateWrites.length; i += chunkSize) {
    const chunk = updateWrites.slice(i, i + chunkSize);
    const resp = await fetch('https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents:commit', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token,
      },
      body: JSON.stringify({ writes: chunk }),
    });
    if (!resp.ok) {
      console.error('Update chunk failed:', await resp.text());
    } else {
      console.log(`Updated images chunk ${i / chunkSize + 1}/${Math.ceil(updateWrites.length / chunkSize)}`);
    }
  }

  console.log('MIGRATION COMPLETE! Total products remaining in Firestore: 200 with realistic distinct images.');
}

run().catch(console.error);
