async function delay(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function getDDGImage(query) {
  try {
    const pageUrl = `https://duckduckgo.com/?q=${encodeURIComponent(query)}&iax=images&ia=images`;
    const pageResp = await fetch(pageUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.5',
      },
    });
    const html = await pageResp.text();
    const vqdMatch = html.match(/vqd=([\d-]+)&/) || html.match(/vqd=["']([\d-]+)["']/);
    if (!vqdMatch) return null;
    const vqd = vqdMatch[1];

    await delay(500);

    const apiUrl = `https://duckduckgo.com/i.js?l=us-en&o=json&q=${encodeURIComponent(query)}&vqd=${vqd}&f=,,,type:photo,&p=1`;
    const apiResp = await fetch(apiUrl, {
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': 'application/json, text/javascript, */*; q=0.01',
        'Referer': 'https://duckduckgo.com/',
      },
    });
    if (!apiResp.ok) return null;
    const data = await apiResp.json();
    if (data.results && data.results.length > 0) {
      // Find clean image
      const good = data.results.find(r => r.image && r.image.startsWith('https://') && !r.image.includes('lookaside') && !r.image.includes('fbcdn'));
      return good ? good.image : data.results[0].image;
    }
    return null;
  } catch (err) {
    return null;
  }
}

async function test() {
  const list = [
    'Acer Aspire 7 Core i5-12450H RTX 2050',
    'All-in-One Apple iMac 24 inch M3',
    'Apple Mac Mini M2',
    'CPU AMD Ryzen 5 5600X box',
    'CPU Intel Core i7-14700K box',
    'Samsung Galaxy S24 Ultra phone',
    'Màn hình Dell UltraSharp U2724D',
    'Bàn phím cơ Keychron K8 Pro',
  ];
  for (const q of list) {
    const img = await getDDGImage(q + ' product');
    console.log(q, '=>', img);
    await delay(1200);
  }
}

test();
