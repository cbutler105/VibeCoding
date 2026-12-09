const fs = require('fs');
const path = require('path');
const feed = /https:\/\/[^"]*?\/_packaging\/[^"]*?\/npm\/registry\//g;

function walk(dir, out = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name === 'node_modules' || e.name === '.git') continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, out);
    else if (e.name === 'package-lock.json') out.push(p);
  }
  return out;
}

const files = walk(process.cwd());
if (!files.length) console.log('No package-lock.json found.');
for (const f of files) {
  const text = fs.readFileSync(f, 'utf8');
  const n = (text.match(feed) || []).length;
  fs.writeFileSync(f, text.replace(feed, 'https://registry.npmjs.org/'));
  console.log(`${f}: rewrote ${n} URLs`);
}