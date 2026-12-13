// Fresh-tab CDP probe with streaming logs.
// Usage: node cdp_probe.mjs <url> <waitSeconds> <screenshotPath|-> [evalExpr ...]
const [url, waitArg, shotPath, ...evalExprs] = process.argv.slice(2);
const waitSec = Number(waitArg || 20);
const PORT = process.env.CDP_PORT || "9333";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
for (const t of list) if (t.type === "page") await fetch(`http://127.0.0.1:${PORT}/json/close/${t.id}`);
const page = await (await fetch(`http://127.0.0.1:${PORT}/json/new?about:blank`, { method: "PUT" })).json();

const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
const send = (method, params = {}, timeoutMs = 8000) =>
  new Promise((resolve) => {
    const mid = ++id;
    const timer = setTimeout(() => {
      pending.delete(mid);
      resolve({ __timeout: true });
    }, timeoutMs);
    pending.set(mid, (v) => {
      clearTimeout(timer);
      resolve(v);
    });
    ws.send(JSON.stringify({ id: mid, method, params }));
  });

const t0 = Date.now();
const stamp = () => `+${((Date.now() - t0) / 1000).toFixed(1)}s`;
const seen = new Set();
let exceptionCount = 0;

ws.addEventListener("message", (ev) => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) {
    pending.get(m.id)(m.result ?? m.error);
    pending.delete(m.id);
    return;
  }
  if (m.method === "Runtime.consoleAPICalled") {
    const text = (m.params.args || [])
      .map((a) => a.value ?? a.description ?? a.unserializableValue ?? "")
      .join(" ");
    const line = `[${stamp()}][${m.params.type}] ${text}`.slice(0, 500);
    if (!seen.has(line.replace(/^\[\+\d+\.\ds\]/, ""))) {
      seen.add(line.replace(/^\[\+\d+\.\ds\]/, ""));
      console.log(line);
    }
  } else if (m.method === "Runtime.exceptionThrown") {
    exceptionCount++;
    const d = m.params.exceptionDetails;
    const txt = d.exception?.description || d.text;
    console.log(`[${stamp()}][EXCEPTION] ${String(txt).split("\n").slice(0, 5).join(" | ")}`.slice(0, 700));
  }
});

await new Promise((r) => ws.addEventListener("open", r));
await send("Runtime.enable");
await send("Log.enable");
await send("Page.enable");
const nav = await send("Page.navigate", { url }, 15000);
console.log(`[${stamp()}] navigate -> ${JSON.stringify(nav).slice(0, 120)}`);

for (let i = 0; i < waitSec; i++) await sleep(1000);

for (const expr of evalExprs) {
  const r = await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true }, 6000);
  console.log(`[eval] ${expr} => ${JSON.stringify(r?.result?.value ?? r).slice(0, 500)}`);
}

if (shotPath && shotPath !== "-") {
  const shot = await send("Page.captureScreenshot", { format: "png" }, 15000);
  if (shot?.data) {
    const fs = await import("node:fs");
    fs.writeFileSync(shotPath, Buffer.from(shot.data, "base64"));
    console.log(`screenshot -> ${shotPath}`);
  } else console.log("screenshot failed", JSON.stringify(shot).slice(0, 200));
}
console.log(`done, exceptions=${exceptionCount}`);
process.exit(0);