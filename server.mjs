import { randomBytes, randomInt } from 'node:crypto';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { networkInterfaces } from 'node:os';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyAction, createGame, joinGame, roomView, RuleError } from './public/game.js';

const root = fileURLToPath(new URL('./public/', import.meta.url));
const files = new Map([
  ['/', ['index.html', 'text/html; charset=utf-8']],
  ['/style.css', ['style.css', 'text/css; charset=utf-8']],
  ['/app.js', ['app.js', 'text/javascript; charset=utf-8']],
  ['/game.js', ['game.js', 'text/javascript; charset=utf-8']],
  ['/assets/bridge.webp', ['assets/bridge.webp', 'image/webp']],
  ['/assets/mara.webp', ['assets/mara.webp', 'image/webp']],
  ['/assets/ruy.webp', ['assets/ruy.webp', 'image/webp']],
  ['/assets/watch.webp', ['assets/watch.webp', 'image/webp']],
]);
const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const roomLifetime = 6 * 60 * 60 * 1000;

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function sessionToken() {
  return randomBytes(24).toString('base64url');
}

function send(response, status, data) {
  response.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  response.end(JSON.stringify(data));
}

async function parseBody(request) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size <= 2048) chunks.push(chunk);
  }
  if (size > 2048) throw new HttpError(413, 'La jugada supera el tamaño permitido.');
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new HttpError(400, 'La jugada no es válida.');
  }
}

export function makeServer() {
  const rooms = new Map();

  return createServer(async (request, response) => {
    try {
      const { pathname } = new URL(request.url, 'http://localhost');
      if (pathname === '/api/rooms' && request.method === 'POST') {
        const now = Date.now();
        for (const [code, room] of rooms) {
          if (now - room.touched >= roomLifetime) rooms.delete(code);
        }
        let code;
        do {
          code = Array.from({ length: 5 }, () => alphabet[randomInt(alphabet.length)]).join('');
        } while (rooms.has(code));
        const token = sessionToken();
        const state = createGame({ waiting: true, seed: randomInt(2 ** 32) });
        rooms.set(code, { state, tokens: [token], touched: now });
        send(response, 201, { code, token, actor: 0, state: roomView(state) });
        return;
      }
      const route = /^\/api\/rooms\/([A-Z2-9]{5})(?:\/(join|action))?$/.exec(pathname);
      if (route) {
        const [, code, operation] = route;
        const room = rooms.get(code);
        const now = Date.now();
        if (!room || now - room.touched >= roomLifetime) {
          rooms.delete(code);
          throw new HttpError(404, 'La sala ya no está disponible.');
        }
        if (operation === 'join' && request.method === 'POST') {
          const state = joinGame(room.state);
          const token = sessionToken();
          room.state = state;
          room.tokens.push(token);
          room.touched = now;
          send(response, 200, { code, token, actor: 1, state: roomView(state) });
          return;
        }
        const actor = room.tokens.indexOf(request.headers['x-room-token']);
        if (actor === -1) throw new HttpError(403, 'Tu acceso a la sala ya no es válido.');
        if (!operation && request.method === 'GET') {
          room.touched = now;
          send(response, 200, { state: roomView(room.state) });
          return;
        }
        if (!operation && request.method === 'DELETE') {
          rooms.delete(code);
          send(response, 200, {});
          return;
        }
        if (operation === 'action' && request.method === 'POST') {
          const body = await parseBody(request);
          if (rooms.get(code) !== room) throw new HttpError(404, 'La sala ya no está disponible.');
          if (body?.version !== room.state.version) throw new HttpError(409, 'La partida avanzó. Volvé a elegir la jugada.');
          room.state = applyAction(room.state, actor, body.action);
          room.touched = now;
          send(response, 200, { state: roomView(room.state) });
          return;
        }
        throw new HttpError(405, 'Método no disponible.');
      }
      const file = files.get(pathname);
      if (!file || !['GET', 'HEAD'].includes(request.method)) throw new HttpError(404, 'No se encontró esta página.');
      const [path, type] = file;
      const content = await readFile(resolve(root, path));
      response.writeHead(200, { 'Content-Type': type, 'Content-Length': content.length, 'X-Content-Type-Options': 'nosniff' });
      response.end(request.method === 'HEAD' ? undefined : content);
    } catch (error) {
      if (error instanceof HttpError) send(response, error.status, { error: error.message });
      else if (error instanceof RuleError) send(response, 409, { error: error.message });
      else {
        console.error(error);
        send(response, 500, { error: 'El servidor no pudo completar la acción.' });
      }
    }
  });
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const port = Number(process.env.PORT ?? 3000);
  makeServer().listen(port, '0.0.0.0', function () {
    const { port: activePort } = this.address();
    console.log(`A la Deriva · http://localhost:${activePort}`);
    for (const address of Object.values(networkInterfaces()).flat()) {
      if (address.family === 'IPv4' && !address.internal) console.log(`LAN · http://${address.address}:${activePort}`);
    }
  });
}
