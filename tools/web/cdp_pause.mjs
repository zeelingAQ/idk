// Interrupt a busy page main thread and dump the JS stack.
// Usage: node cdp_pause.mjs
const PORT = process.env.CDP_PORT || "9333";
const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
const page = list.find((t) => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
let resolvePaused;
const pausedPromise = new Promise((r) => (resolvePaused = r));
const send = (method, params = {}) =>
  new Promise((resolve) => {
    const mid = ++id;
    pending.set(mid, resolve);
    ws.send(JSON.stringify({ id: mid, method, params }));
  });
ws.addEventListener("message", (ev) => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) {
    pending.get(m.id)(m.result ?? m.error);
    pending.delete(m.id);
    return;
  }
  if (m.method === "Debugger.paused") resolvePaused(m.params);
});
await new Promise((r) => ws.addEventListener("open", r));
await send("Debugger.enable");
await send("Debugger.pause");
const paused = await Promise.race([pausedPromise, new Promise((r) => setTimeout(() => r(null), 8000))]);
if (!paused) {
  console.log("no paused event (thread may be blocked in native or already idle)");
} else {
  console.log("reason:", paused.reason);
  for (const f of paused.callFrames.slice(0, 14)) {
    const loc = `${f.url.split("/").pop()}:${f.location.lineNumber + 1}:${f.location.columnNumber + 1}`;
    console.log(`  at ${f.functionName || "(anonymous)"}  [${loc}]`);
  }
}
await send("Debugger.resume");
ws.close();
process.exit(0);