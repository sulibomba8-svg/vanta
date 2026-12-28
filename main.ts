import { app, BrowserWindow, ipcMain, desktopCapturer, screen, shell } from 'electron';
import { keyboard, mouse, Point, Button, straightTo, Key } from '@nut-tree/nut-js';
import * as dotenv from 'dotenv';
import path from 'node:path';

dotenv.config();
let win: BrowserWindow;
let stopped = false;

function createWindow() {
  win = new BrowserWindow({ width: 1120, height: 790, minWidth: 840, minHeight: 640, title: 'Open Skydive', backgroundColor: '#101114', webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, nodeIntegration: false } });
  win.loadFile(path.join(__dirname, '../renderer.html'));
}
app.whenReady().then(createWindow);
app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });

ipcMain.handle('capture', async () => {
  const sources = await desktopCapturer.getSources({ types: ['screen'], thumbnailSize: { width: 1440, height: 900 } });
  if (!sources.length) throw new Error('No screen source is available.');
  return { image: sources[0].thumbnail.toDataURL(), display: screen.getPrimaryDisplay().size };
});
ipcMain.handle('stop', () => { stopped = true; return true; });
ipcMain.handle('plan', async (_event, { instruction, image }) => {
  const key = process.env.NVIDIA_API_KEY;
  if (!key) throw new Error('Add NVIDIA_API_KEY to your local .env file, then restart the app.');
  const base = (process.env.NVIDIA_BASE_URL || 'https://integrate.api.nvidia.com/v1').replace(/\/$/, '');
  const response = await fetch(`${base}/chat/completions`, { method: 'POST', headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' }, body: JSON.stringify({ model: process.env.NVIDIA_MODEL || 'meta/llama-3.2-90b-vision-instruct', temperature: 0.1, max_tokens: 700, messages: [{ role: 'system', content: 'You are a desktop assistant. Return ONLY JSON: {"summary":"...","actions":[{"type":"click","x":0,"y":0},{"type":"type","text":"..."},{"type":"key","key":"ENTER"},{"type":"scroll","direction":"down","amount":500}]}. Coordinates are normalized 0-1000 against the supplied screenshot. Use only these action types. Ask for clarification in summary and return empty actions if unsure. Never submit purchases, send messages, delete data, or change security/account settings.' }, { role: 'user', content: [{ type: 'text', text: `User request: ${instruction}\nPlan a short sequence of safe actions.` }, { type: 'image_url', image_url: { url: image } }] }] }) });
  if (!response.ok) throw new Error(`Model API ${response.status}: ${(await response.text()).slice(0, 400)}`);
  const data: any = await response.json();
  return data.choices?.[0]?.message?.content || '';
});
ipcMain.handle('execute', async (_event, actions: any[]) => {
  stopped = false;
  for (const action of actions.slice(0, 12)) {
    if (stopped) return { stopped: true };
    if (action.type === 'click') {
      const { width, height } = screen.getPrimaryDisplay().size;
      await mouse.move(straightTo(new Point(Math.round(width * action.x / 1000), Math.round(height * action.y / 1000))));
      await mouse.click(Button.LEFT);
    } else if (action.type === 'type') await keyboard.type(String(action.text).slice(0, 1000));
    else if (action.type === 'key') {
      const map: Record<string, Key> = { ENTER: Key.Enter, TAB: Key.Tab, ESC: Key.Escape, BACKSPACE: Key.Backspace, UP: Key.Up, DOWN: Key.Down, LEFT: Key.Left, RIGHT: Key.Right, SPACE: Key.Space };
      if (!map[action.key]) throw new Error(`Unsupported key: ${action.key}`);
      await keyboard.pressKey(map[action.key]); await keyboard.releaseKey(map[action.key]);
    } else if (action.type === 'scroll') await mouse.scrollDown(Math.min(1200, Math.max(0, Number(action.amount) || 400)));
  }
  return { stopped: false };
});
ipcMain.handle('open-settings', () => shell.openPath(path.join(app.getPath('userData'), '.env')));
