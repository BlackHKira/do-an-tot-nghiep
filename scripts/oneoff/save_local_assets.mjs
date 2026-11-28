import fs from 'fs';

const plan = JSON.parse(fs.readFileSync('scripts/restore_plan_200.json', 'utf8'));
const dir = 'web/assets/products';

for (const item of plan) {
  if (item.img1) {
    const b1 = Buffer.from(item.img1.replace(/^data:image\/[a-z]+;base64,/, ''), 'base64');
    fs.writeFileSync(dir + '/' + item.id + '_1.jpg', b1);
  }
  if (item.img2) {
    const b2 = Buffer.from(item.img2.replace(/^data:image\/[a-z]+;base64,/, ''), 'base64');
    fs.writeFileSync(dir + '/' + item.id + '_2.jpg', b2);
  }
}
console.log('Updated web/assets/products for all', plan.length, 'products with authentic electronics photos.');
