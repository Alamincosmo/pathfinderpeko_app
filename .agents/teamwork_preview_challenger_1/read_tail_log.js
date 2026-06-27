const fs = require('fs');
const path = require('path');

const filePath = 'g:\\Desktop\\pathfinderApp\\firebase-debug.log';
const copyPath = path.join(__dirname, 'copy_firebase-debug.log');

try {
  fs.copyFileSync(filePath, copyPath);
  const content = fs.readFileSync(copyPath, 'utf8');
  const lines = content.split('\n');
  console.log(`=== LAST 200 LINES OF firebase-debug.log ===`);
  console.log(lines.slice(-200).join('\n'));
  fs.unlinkSync(copyPath);
} catch (err) {
  console.error('Failed to read firebase-debug.log:', err.message);
}
