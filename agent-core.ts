export type Action =
  | { type: 'click' | 'double_click' | 'move'; x: number; y: number }
  | { type: 'type'; text: string }
  | { type: 'key'; key: string }
  | { type: 'scroll'; direction: 'up' | 'down'; amount: number };

export function parseModelJson(content: string): unknown {
  const cleaned = content.replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/, '').trim();
  const first = cleaned.indexOf('{');
  const last = cleaned.lastIndexOf('}');
  if (first < 0 || last <= first) throw new Error('The model did not return a JSON action. Try again or choose another model.');
  return JSON.parse(cleaned.slice(first, last + 1));
}

export function normalizeAction(value: any): Action {
  if (!value || typeof value !== 'object') throw new Error('The model returned an invalid action.');
  if (['click', 'double_click', 'move'].includes(value.type)) {
    const x = Number(value.x), y = Number(value.y);
    if (!Number.isFinite(x) || !Number.isFinite(y) || x < 0 || x > 1000 || y < 0 || y > 1000) {
      throw new Error('The model returned out-of-range screen coordinates.');
    }
    return { type: value.type, x, y } as Action;
  }
  if (value.type === 'type' && typeof value.text === 'string' && value.text.length <= 1200) return { type: 'type', text: value.text };
  if (value.type === 'key' && typeof value.key === 'string' && value.key.length <= 32) {
    const key = value.key.toUpperCase();
    const allowed = ['ENTER', 'TAB', 'ESC', 'BACKSPACE', 'SPACE', 'UP', 'DOWN', 'LEFT', 'RIGHT', 'CTRL+A', 'CTRL+C', 'CTRL+V', 'CTRL+Z', 'META+A', 'META+C', 'META+V'];
    if (allowed.includes(key)) return { type: 'key', key };
  }
  if (value.type === 'scroll' && ['up', 'down'].includes(value.direction)) {
    return { type: 'scroll', direction: value.direction, amount: Math.max(1, Math.min(900, Number(value.amount) || 300)) };
  }
  throw new Error('The model returned an unsupported action.');
}

export function isHighRiskInstruction(instruction: string) {
  return /\b(send|submit|publish|post|buy|purchase|pay|transfer|delete|erase|remove|password|security settings|privacy settings)\b/i.test(instruction);
}

