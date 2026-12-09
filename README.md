# NEON STRIKE: STRIKE FORCE

A mobile-first, 3D browser FPS built with HTML, CSS, JavaScript and Three.js.

## Run the game

The client is static. Serve the repository root with any local web server, then open the local URL in Chrome.

For example, with Node installed:

```bash
npx serve .
```

Do not open `index.html` directly as a `file://` URL. The 3D engine is loaded as an ES module.

## Controls

- PC: WASD / arrow keys to move, mouse to aim, left click to fire, R to reload, Q to switch weapon, Shift to sprint, Escape to pause.
- Touch: left virtual stick to move, drag the right side of the screen to aim, FIRE / RELOAD / SWAP buttons.
- Gamepad: planned input adapter; not enabled in this first implementation.

## Modes

- Strike Ops: compact arena elimination mission against AI hostiles.
- Battle Royale: larger hostile wave and a shrinking safe zone.

## Multiplayer server

A basic WebSocket presence and position-sync server is included. It is a foundation, not yet a complete competitive multiplayer implementation: authoritative hit validation, matchmaking, accounts, persistence, anti-cheat, dedicated room lifecycle and deployment still need to be implemented.

```bash
npm install
npm start
```

The server listens on port 2567 by default. Set the browser client's server URL in local storage before loading the game:

```js
localStorage.setItem('neon-server-url', 'ws://localhost:2567')
```

For internet multiplayer, deploy the server to a host that supports persistent WebSocket connections and configure the client with its `wss://` URL.

## Project structure

- `index.html` - game shell and menus
- `style.css` - responsive HUD, menus and touch controls
- `src/main.js` - Three.js scene, player, AI, weapons, modes and client networking
- `server/server.js` - WebSocket room/presence server

## Status

Early playable foundation. This is not a finished Warzone-scale game. Next milestones: character animations, original environment art, objective/round rules, squad system, server-authoritative combat, matchmaking, audio, optimization and device testing.
