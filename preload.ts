import { contextBridge, ipcRenderer } from 'electron';
contextBridge.exposeInMainWorld('desktop', { capture: () => ipcRenderer.invoke('capture'), plan: (request: any) => ipcRenderer.invoke('plan', request), execute: (actions: any[]) => ipcRenderer.invoke('execute', actions), stop: () => ipcRenderer.invoke('stop') });
