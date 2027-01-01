// Bake the procedural Canvas art of the web game into PNG files for the Godot port.
// Usage: node tools/bake/bake.mjs
// Needs: node_modules installed (vite) and Chrome installed.
import {createServer} from 'vite'
import {spawn} from 'node:child_process'
import http from 'node:http'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'

const ROOT = path.resolve(import.meta.dirname, '../..')
const OUT = path.join(ROOT, 'godot/assets/art')
const CHROME = process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe'
const DEV_PORT = 5199, CDP_PORT = 9333, SAVE_PORT = 5211

const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a)
const sleep = (ms) => new Promise(r => setTimeout(r, ms))
const STATE = {files: 0, bytes: 0, meta: null, done: false}

async function cdpTarget() {
  for (let i = 0; i < 100; i++) {
    try {
      const res = await fetch(`http://127.0.0.1:${CDP_PORT}/json/list`)
      const list = await res.json()
      const page = list.find(t => t.type === 'page')
      if (page) return page.webSocketDebuggerUrl
    } catch {}
    await sleep(200)
  }
  throw new Error('Chrome CDP not ready')
}

const saveServer = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://x')
  const chunks = []
  req.on('data', c => chunks.push(c))
  req.on('end', () => {
    const body = Buffer.concat(chunks)
    try {
      if (url.pathname === '/save') {
        const name = url.searchParams.get('name')
        if (!/^[a-z0-9_]+$/i.test(name || '')) throw new Error('bad name')
        fs.mkdirSync(OUT, {recursive: true})
        fs.writeFileSync(path.join(OUT, name + '.png'), body)
        STATE.files++; STATE.bytes += body.length
        if (STATE.files % 20 === 0) log('saved', STATE.files, 'files')
      } else if (url.pathname === '/meta') {
        STATE.meta = JSON.parse(body.toString())
        fs.writeFileSync(path.join(OUT, 'manifest.json'), body)
        STATE.done = true
        log('meta saved, done')
      }
      res.writeHead(200, {'Access-Control-Allow-Origin': '*'}).end('ok')
    } catch (e) {
      log('save error', e.message)
      res.writeHead(500).end('err')
    }
  })
})
await new Promise(r => saveServer.listen(SAVE_PORT, '127.0.0.1', r))

const server = await createServer({root: ROOT, server: {host: '127.0.0.1', port: DEV_PORT, strictPort: true}, logLevel: 'error'})
await server.listen()
log('vite ready')
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'bake-chrome-'))
const chrome = spawn(CHROME, [
  '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
  `--remote-debugging-port=${CDP_PORT}`, `--user-data-dir=${profile}`, 'about:blank',
], {stdio: 'ignore'})

let ws, nextId = 1
const pending = new Map()
try {
  ws = new WebSocket(await cdpTarget())
  await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej })
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id) }
    if (m.method === 'Runtime.exceptionThrown') log('[page error]', m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text)
    if (m.method === 'Runtime.consoleAPICalled' && m.params.type === 'error') log('[console]', m.params.args.map(a => a.value || a.description).join(' '))
  }
  const send = (method, params = {}) => new Promise((res, rej) => {
    const id = nextId++
    pending.set(id, (m) => m.error ? rej(new Error(method + ': ' + m.error.message)) : res(m.result))
    ws.send(JSON.stringify({id, method, params}))
  })
  await send('Page.enable')
  await send('Runtime.enable')
  await send('Page.navigate', {url: `http://127.0.0.1:${DEV_PORT}/tools/bake/bake.html`})
  let ready = false
  for (let i = 0; i < 150; i++) {
    const r = await send('Runtime.evaluate', {expression: 'typeof window.__bake', returnByValue: true})
    if (r.result.value === 'function') { ready = true; break }
    await sleep(200)
  }
  if (!ready) throw new Error('bake page not ready')
  log('page ready, start bake')
  const r = await send('Runtime.evaluate', {expression: 'window.__bake().then(x => x, e => "ERR: " + e.message)', awaitPromise: true, returnByValue: true})
  log('bake returned:', r.result.value)
  for (let i = 0; i < 100 && !STATE.done; i++) await sleep(100)
  if (!STATE.done) throw new Error('bake did not finish; files=' + STATE.files)
  log(`DONE: ${STATE.files} PNG files, ${(STATE.bytes / 1024 / 1024).toFixed(2)} MB -> godot/assets/art/`)
} catch (e) {
  log('ERROR', e.message)
  process.exitCode = 1
} finally {
  try { ws && ws.close() } catch {}
  chrome.kill()
  await server.close()
  saveServer.close()
  try { fs.rmSync(profile, {recursive: true, force: true}) } catch {}
}
