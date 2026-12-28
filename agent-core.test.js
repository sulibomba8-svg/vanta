const test = require('node:test');
const assert = require('node:assert/strict');
const { isHighRiskInstruction, normalizeAction, parseModelJson } = require('../dist/agent-core.js');

test('parses plain and fenced model JSON', () => {
  assert.deepEqual(parseModelJson('{"done":true}'), { done: true });
  assert.deepEqual(parseModelJson('```json\n{"done":true}\n```'), { done: true });
});

test('normalizes supported actions and caps scroll distance', () => {
  assert.deepEqual(normalizeAction({ type: 'click', x: 1000, y: 0 }), { type: 'click', x: 1000, y: 0 });
  assert.deepEqual(normalizeAction({ type: 'key', key: 'ctrl+a' }), { type: 'key', key: 'CTRL+A' });
  assert.deepEqual(normalizeAction({ type: 'scroll', direction: 'down', amount: 5000 }), { type: 'scroll', direction: 'down', amount: 900 });
});

test('rejects unsupported and out-of-range actions', () => {
  assert.throws(() => normalizeAction({ type: 'click', x: 1001, y: 1 }), /coordinates/);
  assert.throws(() => normalizeAction({ type: 'execute', command: 'rm -rf' }), /unsupported action/);
  assert.throws(() => normalizeAction({ type: 'type', text: 'x'.repeat(1201) }), /unsupported action/);
});

test('blocks common high-impact task requests', () => {
  assert.equal(isHighRiskInstruction('Send this email'), true);
  assert.equal(isHighRiskInstruction('Delete the old draft'), true);
  assert.equal(isHighRiskInstruction('Open the browser and search for weather'), false);
});
