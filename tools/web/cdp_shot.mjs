// Attach to the current page, optionally evaluate expressions, screenshot.
// Usage: node cdp_shot.mjs <outPath> [evalExpr ...]
const [shotPath, ...evalExprs] = process.argv.slice(2);
const PORT = process.env.CDP_PORT || "9333";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
const page = list.find((t) => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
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
  }
});
await new Promise((r) => ws.addEventListener("open", r));
for (const expr of evalExprs) {
  const r = await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true });
  console.log(`[eval] ${expr} => ${JSON.stringify(r?.result?.value ?? r).slice(0, 800)}`);
}
if (shotPath) {
  const shot = await send("Page.captureScreenshot", { format: "png" });
  const fs = await import("node:fs");
  if (shot?.data) {
    fs.writeFileSync(shotPath, Buffer.from(shot.data, "base64"));
    console.log(`screenshot -> ${shotPath}`);
  } else console.log("shot failed", JSON.stringify(shot).slice(0, 200));
}
ws.close();
process.exit(0);