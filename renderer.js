const $ = (selector) => document.querySelector(selector);
const conversation = $('#conversation');
let running = false;
let mediaRecorder = null;
let mediaStream = null;
let recordingChunks = [];
let recordTimer = null;
let markerTimer = null;
let lastCaptureAt = 0;

function setStatus(message) { $('#status').textContent = message; }

function addBubble(label, text, kind = 'system') {
  const node = document.createElement('div');
  node.className = `bubble ${kind}`;
  const title = document.createElement('span');
  title.className = 'label';
  title.textContent = label;
  const body = document.createElement('span');
  body.textContent = text;
  node.append(title, body);
  conversation.append(node);
  conversation.scrollTop = conversation.scrollHeight;
  while (conversation.children.length > 80) conversation.firstElementChild.remove();
}

async function refreshScreen({ quiet = false } = {}) {
  try {
    const result = await window.desktop.capture();
    $('#screen').src = result.image;
    $('#screen').hidden = false;
    $('#screenEmpty').hidden = true;
    $('#captureState').textContent = `${result.width} × ${result.height}`;
    lastCaptureAt = Date.now();
  } catch (error) {
    $('#captureState').textContent = 'Permission needed';
    if (!quiet) setStatus(error.message || String(error));
  }
}

function openSettings() {
  $('#settingsDialog').classList.add('open');
  $('#apiKey').value = '';
  window.desktop.getSettings().then((settings) => {
    $('#baseUrl').value = settings.baseUrl;
    $('#model').value = settings.model;
    $('#modelState').textContent = settings.hasKey ? `Ready · ${settings.model}` : 'Model not configured';
    $('#secureNote').textContent = settings.secureStorage
      ? 'The API key is encrypted with the operating system’s secure storage before it is saved.'
      : 'Secure storage is unavailable. A new API key cannot be saved on this system.';
  }).catch((error) => setStatus(error.message || String(error)));
}

async function startRun() {
  if (running) return;
  const instruction = $('#prompt').value.trim();
  if (!instruction) { setStatus('Describe what you want the agent to do.'); $('#prompt').focus(); return; }
  running = true;
  $('#start').disabled = true;
  $('#stop').disabled = false;
  $('#voice').disabled = true;
  addBubble('You', instruction, 'you');
  $('#prompt').value = '';
  setStatus('Starting…');
  try {
    const result = await window.desktop.run({ instruction });
    if (result.stopped) setStatus('Stopped. You can give it another task.');
    else if (result.limitReached) setStatus('Stopped at the safe step limit. Check the screen and continue with a new request.');
    else setStatus('Finished. The agent is ready for another task.');
  } catch (error) {
    setStatus(error.message || String(error));
  } finally {
    running = false;
    $('#start').disabled = false;
    $('#stop').disabled = true;
    $('#voice').disabled = false;
    refreshScreen({ quiet: true });
  }
}

window.desktop.onAgentEvent((event) => {
  if (event.event === 'started') {
    setStatus('Working. Press Stop to interrupt.');
  } else if (event.event === 'thinking') {
    setStatus(`Step ${event.step}: looking at the screen…`);
  } else if (event.event === 'progress') {
    if (event.message) addBubble(`Step ${event.step}`, event.message);
    setStatus(`Step ${event.step}: continuing…`);
  } else if (event.event === 'action') {
    const a = event.action;
    let description = a.type;
    if (a.type === 'click' || a.type === 'double_click' || a.type === 'move') description += ` at ${Math.round(a.x / 10)}%, ${Math.round(a.y / 10)}%`;
    else if (a.type === 'type') description += ` (“${a.text.slice(0, 90)}”)`;
    else if (a.type === 'key') description += ` (${a.key})`;
    else if (a.type === 'scroll') description += ` ${a.direction}`;
    addBubble(`Action ${event.step}`, description);
    if (Number.isFinite(a.x) && Number.isFinite(a.y)) {
      const img = $('#screen').getBoundingClientRect();
      const wrap = $('.screenWrap').getBoundingClientRect();
      const marker = $('#targetMark');
      marker.style.left = `${img.left - wrap.left + img.width * a.x / 1000}px`;
      marker.style.top = `${img.top - wrap.top + img.height * a.y / 1000}px`;
      marker.hidden = false;
      clearTimeout(markerTimer);
      markerTimer = setTimeout(() => { marker.hidden = true; }, 1250);
    }
    setStatus(`Step ${event.step}: ${description}`);
  } else if (event.event === 'completed') {
    if (event.message) {
      addBubble('Done', event.message);
      if ($('#speakReplies').checked && 'speechSynthesis' in window) {
        window.speechSynthesis.cancel();
        window.speechSynthesis.speak(new SpeechSynthesisUtterance(event.message));
      }
    }
  } else if (event.event === 'stopped') {
    addBubble('Stopped', 'The agent received the stop request.');
  } else if (event.event === 'limit') {
    addBubble('Safety limit', `This task reached the ${event.step}-step limit.`);
  } else if (event.event === 'error') {
    addBubble('Error', event.message || 'The agent stopped because of an error.');
  }
});

$('#start').addEventListener('click', startRun);
$('#stop').addEventListener('click', async () => {
  $('#stop').disabled = true;
  setStatus('Stop requested…');
  await window.desktop.stop();
});
$('#refresh').addEventListener('click', () => refreshScreen());
$('#settingsButton').addEventListener('click', openSettings);
$('#cancelSettings').addEventListener('click', () => $('#settingsDialog').classList.remove('open'));
let forgetSavedKey = false;
$('#forgetKey').addEventListener('click', () => {
  forgetSavedKey = true;
  $('#apiKey').value = '';
  $('#secureNote').textContent = 'The saved key will be removed when you save these settings.';
});
$('#apiKey').addEventListener('input', () => {
  if ($('#apiKey').value) forgetSavedKey = false;
});
$('#testSettings').addEventListener('click', async () => {
  const button = $('#testSettings');
  button.disabled = true;
  try {
    await window.desktop.testSettings({ baseUrl: $('#baseUrl').value, model: $('#model').value, apiKey: $('#apiKey').value });
    $('#secureNote').textContent = 'Connection succeeded. Save settings to use this model.';
  } catch (error) {
    $('#secureNote').textContent = error.message || String(error);
  } finally {
    button.disabled = false;
  }
});
$('#saveSettings').addEventListener('click', async () => {
  const button = $('#saveSettings');
  button.disabled = true;
  try {
    await window.desktop.saveSettings({ baseUrl: $('#baseUrl').value, model: $('#model').value, apiKey: $('#apiKey').value, forgetKey: forgetSavedKey });
    $('#settingsDialog').classList.remove('open');
    $('#apiKey').value = '';
    forgetSavedKey = false;
    const settings = await window.desktop.getSettings();
    $('#modelState').textContent = settings.hasKey ? `Ready · ${settings.model}` : 'Model not configured';
    setStatus('Settings saved.');
  } catch (error) {
    setStatus(error.message || String(error));
  } finally {
    button.disabled = false;
  }
});

$('#voice').addEventListener('click', () => {
  if (mediaRecorder?.state === 'recording') { mediaRecorder.stop(); return; }
  if (!navigator.mediaDevices?.getUserMedia || !window.MediaRecorder) {
    setStatus('This system does not provide microphone recording in this build.');
    return;
  }
  navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true }, video: false }).then((stream) => {
    mediaStream = stream;
    recordingChunks = [];
    const preferred = ['audio/webm;codecs=opus', 'audio/webm'].find((type) => MediaRecorder.isTypeSupported(type));
    mediaRecorder = new MediaRecorder(stream, preferred ? { mimeType: preferred } : undefined);
    mediaRecorder.ondataavailable = (event) => { if (event.data.size) recordingChunks.push(event.data); };
    mediaRecorder.onstop = async () => {
      clearTimeout(recordTimer);
      $('#voice').classList.remove('live');
      $('#voice').textContent = '🎙';
      mediaStream?.getTracks().forEach((track) => track.stop());
      mediaStream = null;
      try {
        setStatus('Transcribing with the configured vision and audio model…');
        const wav = await convertRecordingToWav(new Blob(recordingChunks, { type: mediaRecorder.mimeType }));
        const transcript = await window.desktop.transcribe(wav);
        $('#prompt').value = transcript;
        $('#prompt').focus();
        setStatus('Transcript ready. Review it, then press Start.');
      } catch (error) {
        setStatus(error.message || String(error));
      }
    };
    mediaRecorder.onerror = (event) => setStatus(`Microphone error: ${event.error?.message || 'recording failed'}`);
    mediaRecorder.start(250);
    $('#voice').classList.add('live');
    $('#voice').textContent = '■';
    setStatus('Recording. Click the red button to stop.');
    recordTimer = setTimeout(() => { if (mediaRecorder?.state === 'recording') mediaRecorder.stop(); }, 60_000);
  }).catch((error) => setStatus(`Microphone permission or device error: ${error.message || error}`));
});

async function convertRecordingToWav(blob) {
  const context = new AudioContext();
  try {
    const buffer = await context.decodeAudioData(await blob.arrayBuffer());
    const targetRate = 16000;
    const ratio = buffer.sampleRate / targetRate;
    const samples = Math.max(1, Math.floor(buffer.length / ratio));
    const mono = new Float32Array(samples);
    for (let channel = 0; channel < buffer.numberOfChannels; channel++) {
      const source = buffer.getChannelData(channel);
      for (let i = 0; i < samples; i++) {
        const at = i * ratio;
        const low = Math.floor(at);
        const high = Math.min(source.length - 1, low + 1);
        const value = source[low] * (1 - (at - low)) + source[high] * (at - low);
        mono[i] += value / buffer.numberOfChannels;
      }
    }
    const pcm = new ArrayBuffer(44 + samples * 2);
    const view = new DataView(pcm);
    const write = (offset, text) => { for (let i = 0; i < text.length; i++) view.setUint8(offset + i, text.charCodeAt(i)); };
    write(0, 'RIFF'); view.setUint32(4, 36 + samples * 2, true); write(8, 'WAVE');
    write(12, 'fmt '); view.setUint32(16, 16, true); view.setUint16(20, 1, true);
    view.setUint16(22, 1, true); view.setUint32(24, targetRate, true); view.setUint32(28, targetRate * 2, true);
    view.setUint16(32, 2, true); view.setUint16(34, 16, true); write(36, 'data'); view.setUint32(40, samples * 2, true);
    for (let i = 0; i < samples; i++) view.setInt16(44 + i * 2, Math.max(-1, Math.min(1, mono[i])) * 32767, true);
    const bytes = new Uint8Array(pcm);
    let binary = '';
    for (let i = 0; i < bytes.length; i += 0x8000) binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
    return btoa(binary);
  } finally {
    await context.close();
  }
}

$('#prompt').addEventListener('keydown', (event) => {
  if ((event.metaKey || event.ctrlKey) && event.key === 'Enter') startRun();
});
$('#settingsDialog').addEventListener('click', (event) => {
  if (event.target === $('#settingsDialog')) $('#settingsDialog').classList.remove('open');
});

refreshScreen();
window.desktop.getSettings().then((settings) => {
  $('#modelState').textContent = settings.hasKey ? `Ready · ${settings.model}` : 'Model not configured';
  if (!settings.hasKey) {
    setStatus('Set your NVIDIA API key to finish setup.');
    setTimeout(openSettings, 450);
  }
});
setInterval(() => {
  if ($('#livePreview').checked && Date.now() - lastCaptureAt > 1700) refreshScreen({ quiet: true });
}, 1800);

