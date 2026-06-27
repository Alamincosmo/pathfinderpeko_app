const http = require('http');

const ports = [8080, 8085, 8089, 5001, 8081, 4000, 4400, 9099];

function testPort(port) {
  return new Promise((resolve) => {
    const req = http.request({
      host: '127.0.0.1',
      port: port,
      path: '/',
      method: 'GET',
      timeout: 1000
    }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        resolve({ port, open: true, status: res.statusCode, data: data.substring(0, 100) });
      });
    });

    req.on('error', (err) => {
      resolve({ port, open: false, error: err.message });
    });

    req.on('timeout', () => {
      req.destroy();
      resolve({ port, open: false, error: 'timeout' });
    });

    req.end();
  });
}

async function main() {
  console.log('Testing local ports...');
  for (const port of ports) {
    const res = await testPort(port);
    if (res.open) {
      console.log(`Port ${port} is OPEN! Status: ${res.status}, Sample Data: ${res.data}`);
    } else {
      console.log(`Port ${port} is closed/error: ${res.error}`);
    }
  }
}

main();
