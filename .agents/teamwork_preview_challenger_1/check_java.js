const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

console.log('Environment variables:');
console.log('JAVA_HOME:', process.env.JAVA_HOME);
console.log('PATH:', process.env.PATH);

// Common Java locations
const commonPaths = [
  'C:\\Program Files\\Java',
  'C:\\Program Files (x86)\\Java',
  'C:\\Program Files\\Microsoft\\jdk-*',
  'C:\\Program Files\\Eclipse Foundation\\jdk-*',
  'C:\\Program Files\\Semeru\\jdk-*',
  'C:\\Program Files\\Amazon Corretto\\jdk-*',
  'C:\\Program Files\\Zulu\\zulu-*',
  'C:\\Program Files\\Android\\Android Studio\\jbr', // Android Studio bundled JBR
  'C:\\Program Files\\Android\\Android Studio\\jre',
  'C:\\Users\\user\\AppData\\Local\\Programs\\AdoptOpenJDK',
];

let foundJava = null;

function searchDirectory(dirPattern) {
  const parts = dirPattern.split('\\');
  let currentDirs = [''];
  
  for (const part of parts) {
    if (!part) continue;
    const nextDirs = [];
    for (const cur of currentDirs) {
      const fullPath = cur ? cur + '\\' + part : part;
      if (part.includes('*')) {
        const parent = cur || 'C:';
        const searchPattern = part.replace('*', '');
        try {
          if (fs.existsSync(parent)) {
            const files = fs.readdirSync(parent);
            for (const file of files) {
              if (file.toLowerCase().includes(searchPattern.toLowerCase())) {
                nextDirs.push(path.join(parent, file));
              }
            }
          }
        } catch (e) {}
      } else {
        if (fs.existsSync(fullPath)) {
          nextDirs.push(fullPath);
        }
      }
    }
    currentDirs = nextDirs;
  }
  return currentDirs;
}

console.log('\nSearching for java.exe in common locations...');
for (const p of commonPaths) {
  const matchedDirs = searchDirectory(p);
  for (const dir of matchedDirs) {
    const javaExe = path.join(dir, 'bin', 'java.exe');
    if (fs.existsSync(javaExe)) {
      console.log('Found java.exe:', javaExe);
      foundJava = javaExe;
      break;
    }
  }
  if (foundJava) break;
}

if (!foundJava) {
  // Try running java -version in path
  try {
    const out = execSync('java -version', { stdio: 'pipe' }).toString();
    console.log('java -version output:', out);
  } catch (e) {
    console.log('java -version failed in default PATH.');
  }
}
