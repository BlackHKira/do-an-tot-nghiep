const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

async function ddgImages(q) {
  const page = await fetch('https://duckduckgo.com/?q=' + encodeURIComponent(q) + '&iax=images&ia=images', {
    headers: { 'User-Agent': UA, 'Accept-Language': 'en-US,en;q=0.9' },
  }).then(r => r.text());
  const m = page.match(/vqd=["']?([\d-]+)/) || page.match(/vqd=([\d-]+)&/);
  console.log('html len', page.length, 'vqd', m && m[1]);
  if (!m) return [];
  const u = `https://duckduckgo.com/i.js?l=us-en&o=json&q=${encodeURIComponent(q)}&vqd=${m[1]}&f=,,,,,&p=1`;
  const res = await fetch(u, {
    headers: {
      'User-Agent': UA,
      Accept: 'application/json, text/javascript, */*; q=0.01',
      Referer: 'https://duckduckgo.com/',
      'X-Requested-With': 'XMLHttpRequest',
    },
  });
  console.log('status', res.status);
  if (!res.ok) return [];
  const data = await res.json();
  return data.results || [];
}

for (const q of ['Logitech MX Master 3S', 'Acer Aspire Lite 14', 'JBL Charge 5 speaker']) {
  console.log('\n===', q);
  const rs = await ddgImages(q);
  console.log('results', rs.length);
  for (const r of rs.slice(0, 5)) {
    console.log(' -', r.title, '|', r.width + 'x' + r.height, '|', r.image);
  }
  await new Promise(r => setTimeout(r, 1000));
}
