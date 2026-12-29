const { spawn } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

function findApp() {
  const dist = path.resolve('dist');
  if (process.platform === 'win32') return path.join(dist, 'win-unpacked', 'Open Skydive.exe');
  if (process.platform === 'darwin') {
    for (const entry of fs.readdirSync(dist)) {
      const candidate = path.join(dist, entry, 'Open Skydive.app', 'Contents', 'MacOS', 'Open Skydive');
      if (fs.existsSync(candidate)) return candidate;
    }
  } else {
    const candidate = path.join(dist, 'linux-unpacked', 'open-skydive');
    if (fs.existsSync(candidate)) return candidate;
  }
  throw new Error(`Packaged app executable was not found for ${process.platform}.`);
}

async function main() {
  const executable = findApp();
  const child = spawn(executable, process.platform === 'linux' ? ['--no-sandbox', '--disable-gpu'] : [], {
    env: process.env,
    stdio: 'inherit',
  });
  let exited = false;
  let exitCode = null;
  let spawnError;
  child.once('error', (error) => { spawnError = error; exited = true; });
  child.once('exit', (code) => { exitCode = code; exited = true; });
  try {
    await new Promise((resolve) => setTimeout(resolve, 8000));
    if (spawnError) throw spawnError;
    if (exited) throw new Error(`Packaged app exited during startup (code ${exitCode}).`);
    console.log(`Packaged app process stayed running for 8 seconds on ${process.platform}.`);
  } finally {
    if (!exited) child.kill();
  }
}

main().catch((error) => {
  console.error(error.message || error);
  process.exitCode = 1;
});
