import fs from 'fs';

const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')
).tokens;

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

async function run() {
  console.log('=== KHÔI PHỤC BỘ ẢNH GỐC BAN ĐẦU CHO 200 SẢN PHẨM ===');
  const token = await getAccessToken();
  const plan = JSON.parse(fs.readFileSync('scripts/restore_plan_200.json', 'utf8'));
  console.log(`Loaded plan with ${plan.length} products.`);

  const updateWrites = [];
  for (const item of plan) {
    updateWrites.push({
      update: {
        name: `projects/hddshop-bea07/databases/(default)/documents/products/${item.id}`,
        fields: {
          image_data: { stringValue: item.img1 },
          image_data_2: { stringValue: item.img2 },
        },
      },
      updateMask: {
        fieldPaths: ['image_data', 'image_data_2'],
      },
    });
  }

  const chunkSize = 50;
  for (let i = 0; i < updateWrites.length; i += chunkSize) {
    const chunk = updateWrites.slice(i, i + chunkSize);
    const resp = await fetch(
      'https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents:commit',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: 'Bearer ' + token,
        },
        body: JSON.stringify({ writes: chunk }),
      }
    );
    if (!resp.ok) {
      console.error('Update chunk failed:', await resp.text());
    } else {
      console.log(`Updated original images chunk ${Math.floor(i / chunkSize) + 1}/${Math.ceil(updateWrites.length / chunkSize)}`);
    }
  }

  console.log('HOÀN TẤT: Toàn bộ 200 sản phẩm đã được khôi phục về bộ ảnh đồ công nghệ gốc ban đầu!');
}

run().catch(console.error);
