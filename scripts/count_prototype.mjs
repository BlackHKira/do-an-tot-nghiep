import fs from 'fs';
const content = fs.readFileSync('c:/code/đồ án/prototype/prototype.html', 'utf8');
const regex = /"slug":\s*"([^"]+)"/g;
const slugs = [];
let match;
while ((match = regex.exec(content)) !== null) {
  slugs.push(match[1]);
}
console.log('Total slugs in prototype.html:', slugs.length);
