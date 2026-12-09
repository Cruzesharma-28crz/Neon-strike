const WebSocket = require('ws');
const crypto = require('crypto');
const PORT = Number(process.env.PORT || 2567);
const wss = new WebSocket.Server({ port: PORT });
const clients = new Map();
const rooms = new Map();
const safeNumber = (v, fallback=0) => Number.isFinite(Number(v)) ? Math.max(-10000, Math.min(10000, Number(v))) : fallback;

function broadcast(room, payload, except) {
  const data = JSON.stringify(payload);
  for (const [id, c] of clients) if (c.room === room && id !== except && c.ws.readyState === WebSocket.OPEN) c.ws.send(data);
}
wss.on('connection', ws => {
  const id = crypto.randomUUID();
  const client = { id, ws, room: 'lobby', mode: 'cs', x: 0, y: 1.7, z: 0, yaw: 0, joinedAt: Date.now() };
  clients.set(id, client);
  ws.send(JSON.stringify({ type: 'connected', id }));
  ws.on('message', raw => {
    if (raw.length > 4096) return;
    let msg; try { msg = JSON.parse(raw.toString()); } catch { return; }
    if (msg.type === 'join') {
      const mode = msg.mode === 'br' ? 'br' : 'cs';
      const room = typeof msg.room === 'string' && /^[a-zA-Z0-9_-]{1,32}$/.test(msg.room) ? msg.room : mode + '-public';
      client.mode = mode; client.room = room;
      if (!rooms.has(room)) rooms.set(room, new Set());
      rooms.get(room).add(id);
      ws.send(JSON.stringify({ type: 'welcome', id, room, mode, players: roomState(room) }));
      broadcast(room, { type: 'player-joined', id }, id);
      return;
    }
    if (msg.type === 'move') {
      client.x = safeNumber(msg.x); client.y = safeNumber(msg.y, 1.7); client.z = safeNumber(msg.z); client.yaw = safeNumber(msg.yaw);
    }
  });
  ws.on('close', () => {
    const c = clients.get(id); if (!c) return;
    if (rooms.has(c.room)) { rooms.get(c.room).delete(id); broadcast(c.room, { type: 'player-left', id }); if (!rooms.get(c.room).size) rooms.delete(c.room); }
    clients.delete(id);
  });
});
function roomState(room) { return [...clients.values()].filter(c => c.room === room).map(({id,x,y,z,yaw,mode}) => ({id,x,y,z,yaw,mode})); }
setInterval(() => {
  for (const room of rooms.keys()) broadcast(room, { type: 'state', players: roomState(room) });
}, 50);
console.log('NEON STRIKE realtime server listening on :' + PORT);
