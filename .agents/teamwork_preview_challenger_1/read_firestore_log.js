const fs = require('fs');
const path = require('path');

const filePath = 'g:\\Desktop\\pathfinderApp\\firestore-debug.log';
const copyPath = path.join(__dirname, 'copy_firestore-debug.log');

try {
  fs.copyFileSync(filePath, copyPath);
  const content = fs.readFileSync(copyPath, 'utf8');
  const lines = content.split('\n');
  console.log('Total lines in firestore-debug.log:', lines.length);
  console.log('=== LOG LINES WITH triggers/events/errors ===');
  for (const line of lines) {
    if (line.toLowerCase().includes('trigger') || 
        line.toLowerCase().includes('event') || 
        line.toLowerCase().includes('error') || 
        line.toLowerCase().includes('warn') ||
        line.toLowerCase().includes('squad')) {
      console.log(line);
    }
  }
  fs.unlinkSync(copyPath);
} catch (err) {
  console.error('Failed to read firestore-debug.log:', err.message);
}
