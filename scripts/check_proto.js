const fs = require('fs');
const html = fs.readFileSync('c:/code/đồ án/prototype/prototype.html', 'utf8');
const imgMatches = [...html.matchAll(/src=['"]([^'"]+)['"]/g)].map(m => m[1]);
console.log('Total img srcs:', imgMatches.length);
console.log('Unique srcs:', new Set(imgMatches).size);
console.log('Sample srcs:', [...new Set(imgMatches)].slice(0, 15));
