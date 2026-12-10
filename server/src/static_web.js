const fs = require('node:fs');
const path = require('node:path');
const { pipeline } = require('node:stream');
const types = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript',
  '.mjs': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.png': 'image/png', '.svg': 'image/svg+xml', '.css': 'text/css', '.otf': 'font/otf', '.ttf': 'font/ttf' };

function serveWeb(request, response, directory, basePath = '/') {
  if (!directory || !['GET', 'HEAD'].includes(request.method)) return false;
  const url = new URL(request.url, 'http://localhost');
  if (url.pathname === '/api' || url.pathname.startsWith('/api/')) return false;
  const base = '/' + basePath.split('/').filter(Boolean).join('/');
  const prefix = base === '/' ? '/' : base + '/';
  if (base !== '/' && (url.pathname === base || url.pathname === '/')) {
    response.writeHead(308, { Location: prefix }); response.end(); return true;
  }
  if (!url.pathname.startsWith(prefix)) return false;
  let relative;
  try { relative = decodeURIComponent(url.pathname.slice(prefix.length)); }
  catch { response.writeHead(400); response.end(); return true; }
  const root = path.resolve(directory);
  let file = path.resolve(root, relative || 'index.html');
  if (file !== root && !file.startsWith(root + path.sep)) {
    response.writeHead(403); response.end(); return true;
  }
  if (!fs.existsSync(file) || !fs.statSync(file).isFile()) {
    // Unknown assets must be 404; only application routes receive the SPA shell.
    if (path.extname(relative)) { response.writeHead(404); response.end(); return true; }
    file = path.join(root, 'index.html');
  }
  response.writeHead(200, {
    'Content-Type': types[path.extname(file)] || 'application/octet-stream',
    'Cache-Control': 'no-cache',
    'X-Content-Type-Options': 'nosniff',
    'Cross-Origin-Opener-Policy': 'same-origin',
    'Cross-Origin-Embedder-Policy': 'credentialless',
  });
  if (request.method === 'HEAD') response.end();
  else pipeline(fs.createReadStream(file), response, () => {});
  return true;
}
module.exports = { serveWeb };
