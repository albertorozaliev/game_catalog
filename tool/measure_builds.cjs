const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { chromium } = require('playwright');
const { startPocketBase } = require('./pocketbase_test_server.cjs');
function files(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap(entry => {
    const file = path.join(dir, entry.name);
    return entry.isDirectory() ? files(file) : [file];
  });
}
async function main() {
  const channel = process.env.BROWSER_CHANNEL || 'chrome';
  const browser = await chromium.launch(channel === 'chromium' ? {} : { channel });
  const results = [];
  try {
    for (const variant of [process.env.BASELINE_BUILD || 'baseline', 'js-release', 'wasm']) {
      const root = path.resolve('build', variant);
      const all = files(root);
      const bytes = all.reduce((n, file) => n + fs.statSync(file).size, 0);
      const gzipBytes = all.reduce((n, file) => n + zlib.gzipSync(fs.readFileSync(file), { level: 9 }).length, 0);
      const backend = await startPocketBase({build:root});
      const samples = [], transferred = [];
      try {
        for (let run = 0; run < 5; run++) {
          const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
          const page = await context.newPage();
          await page.addInitScript(() => window.addEventListener('flutter-first-frame', () => {
            window.firstFrameMs = performance.now();
          }, { once: true }));
          const cdp = await context.newCDPSession(page);
          await cdp.send('Network.enable');
          await cdp.send('Network.setCacheDisabled', { cacheDisabled: true });
          // Identical controlled connection for both variants: 10 Mbit/s, 40 ms RTT.
          await cdp.send('Network.emulateNetworkConditions', {
            offline: false, latency: 40, downloadThroughput: 1250000, uploadThroughput: 1250000,
          });
          await page.goto(`${backend.origin}/game_catalog/#/login`);
          await page.waitForFunction(() => window.firstFrameMs > 0, { timeout: 60000 });
          samples.push(await page.evaluate(() => window.firstFrameMs));
          transferred.push(await page.evaluate(() => performance.getEntriesByType('resource').reduce((n, r) => n + r.transferSize, 0)));
          await context.close();
        }
      } finally { await backend.stop(); }
      const median = [...samples].sort((a, b) => a - b)[2];
      const result = { variant, bytes, gzipBytes, files: all.length, firstFrameMs: samples, medianFirstFrameMs: median, transferredBytes: transferred };
      results.push(result);
      console.log(JSON.stringify(result));
    }
    fs.mkdirSync('docs', { recursive: true });
    fs.writeFileSync('docs/build-metrics.json', JSON.stringify({
      browser: await browser.version(), method: '5 fresh contexts, HTTP local server, cache disabled, 10 Mbit/s, 40 ms latency, 1280x900, navigation to flutter-first-frame. Gzip is an offline size estimate; server sends uncompressed files.', results,
    }, null, 2));
  } finally { await browser.close(); }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
