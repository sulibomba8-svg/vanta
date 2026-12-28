import { contextBridge, ipcRenderer } from 'electron';

contextBridge.exposeInMainWorld('desktop', {
  capture: () => ipcRenderer.invoke('screen:capture'),
  transcribe: (audioBase64: string) => ipcRenderer.invoke('voice:transcribe', { audioBase64 }),
  getSettings: () => ipcRenderer.invoke('settings:get'),
  saveSettings: (settings: { baseUrl: string; model: string; apiKey: string; forgetKey?: boolean }) => ipcRenderer.invoke('settings:save', settings),
  testSettings: (settings: { baseUrl: string; model: string; apiKey: string }) => ipcRenderer.invoke('settings:test', settings),
  run: (request: { instruction: string }) => ipcRenderer.invoke('agent:run', request),
  stop: () => ipcRenderer.invoke('agent:stop'),
  onAgentEvent: (callback: (event: any) => void) => {
    const listener = (_event: Electron.IpcRendererEvent, payload: any) => callback(payload);
    ipcRenderer.on('agent-event', listener);
    return () => ipcRenderer.removeListener('agent-event', listener);
  },
});

