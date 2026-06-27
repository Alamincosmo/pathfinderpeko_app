const fs = require('fs');
const path = require('path');

const filePath = 'g:\\Desktop\\pathfinderApp\\firebase-debug.log';
const copyPath = path.join(__dirname, 'copy_firebase-debug.log');

try {
  fs.copyFileSync(filePath, copyPath);
  const content = fs.readFileSync(copyPath, 'utf8');
  const lines = content.split('\n');
  console.log('=== MATCHING LINES FOR squads / updated ===');
  for (const line of lines) {
    if (line.includes('squads') || line.includes('updated') || line.includes('onSquadUpdate')) {
      console.log(line);
    }
  }
  fs.unlinkSync(copyPath);
} catch (err) {
  console.error('Failed to read firebase-debug.log:', err.message);
}
