const fs = require('fs');
const path = require('path');

function printLastLines(filename) {
  const filePath = path.join('g:\\Desktop\\pathfinderApp', filename);
  const copyPath = path.join(__dirname, 'copy_' + filename);
  try {
    fs.copyFileSync(filePath, copyPath);
    const content = fs.readFileSync(copyPath, 'utf8');
    const lines = content.split('\n');
    console.log(`=== LAST 150 LINES OF ${filename} ===`);
    console.log(lines.slice(-150).join('\n'));
    fs.unlinkSync(copyPath);
  } catch (err) {
    console.error(`Failed to read/copy ${filename}:`, err.message);
  }
}

printLastLines('firebase-debug.log');
printLastLines('firestore-debug.log');
