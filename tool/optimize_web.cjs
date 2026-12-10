// Only debugging symbols are removed. Runtime JS/Wasm and licenses stay.
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(process.argv[2] || 'build/web');
if (!fs.existsSync(path.join(root, 'flutter_bootstrap.js'))) throw Error('Not a Flutter web build');
let saved = 0;
function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const file = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(file);
    else if (file.endsWith('.symbols')) {
      saved += fs.statSync(file).size;
      fs.unlinkSync(file);
    }
  }
}
walk(root);
console.log(JSON.stringify({ removedDebugSymbolsBytes: saved }));
