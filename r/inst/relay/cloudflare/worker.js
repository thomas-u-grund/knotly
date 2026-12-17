// knotly relay on Cloudflare Workers: the same protocol as ../relay.py, one Durable Object per class.
// Student requests wait in the object's memory until R has fetched them (a long poll) and sent the answers.
// Stored: only the class secret, deleted when the class ends. Drawings and names are never written anywhere.
import { DurableObject } from "cloudflare:workers";

const MAX_BODY = 512 * 1024;             // bytes of one student request
const MAX_ANSWERS = 32 * 1024 * 1024;    // bytes of one poll of R: many pages at once when a class starts
const MAX_WAITING = 600;                 // student requests waiting for one class
const ANSWER_WAIT = 25000, POLL_WAIT = 15000, EXPIRE = 60000, BATCH = 500;    // BATCH: the first request waits for others, so that R asks less often
// Budgets, so that a free Cloudflare account is not used up by one class or one runaway page (set DAY_CLASSES, CLASS_TOTAL
// and CLASS_HOUR under [vars] to change them). A class that is over its budget answers 429; the organiser sees it in R.
const num = (v, d) => Number.isFinite(Number(v)) && Number(v) > 0 ? Number(v) : d;
const CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";   // no I, O, 0, 1

const reply = (status, type, body) => new Response(body, {status, headers: {"Content-Type": type, "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff", "Referrer-Policy": "no-referrer"}});
const text = (status, body) => reply(status, "text/plain; charset=utf-8", body);
const json = (status, x) => reply(status, "application/json", JSON.stringify(x));
const page = (status, body) => reply(status, "text/html; charset=utf-8",
  "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>knotly relay</title>" +
  "<p style='font:18px sans-serif;margin:40px'>" + body + "</p>");
const random = (n, chars) => Array.from(crypto.getRandomValues(new Uint8Array(n)), b => chars[b % chars.length]).join("");

// an answer from R, checked: a status Response accepts (and with no body where there must be none), a content type without line breaks
const TYPE = /^[A-Za-z0-9!#$&^_.+\/;=, -]{1,100}$/;
function answerOf(a) {
  const st = Number.isInteger(a.status) && a.status >= 200 && a.status <= 599 ? a.status : 502;
  const type = typeof a.type === "string" && TYPE.test(a.type) ? a.type : "text/plain; charset=utf-8";
  return reply(st, type, st === 204 || st === 304 ? null : String(a.body === undefined || a.body === null ? "" : a.body));
}
const same = (a, b) => { if (typeof a !== "string" || typeof b !== "string" || a.length !== b.length) return false;
  let d = 0; for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i); return d === 0; };

// the body as text, or null if it is longer than max (it is read first: answering while it is still arriving fails)
async function bodyText(request, max) {
  const b = await request.arrayBuffer();
  return b.byteLength > max ? null : new TextDecoder().decode(b);
}

function stub(env, code) {
  const ns = env.JURISDICTION ? env.CLASSES.jurisdiction(env.JURISDICTION) : env.CLASSES;
  return ns.get(ns.idFromName(code));
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname;
    if (request.headers.get("Service-Worker") !== null) return text(403, "no service workers");   // no page here may register one
    if (!path.startsWith("/_tunnel/")) return this.route(request, env, path);
    // a class run from a page on the teacher's computer: the browser needs permission; the secret still protects a class
    if (request.method === "OPTIONS") return new Response(null, {status: 204, headers: {"Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST", "Access-Control-Allow-Headers": "Content-Type, X-Tunnel-Code, X-Tunnel-Secret",
      "Access-Control-Max-Age": "86400"}});
    const res = await this.route(request, env, path);
    const open = new Response(res.body, res);
    open.headers.set("Access-Control-Allow-Origin", "*");
    return open;
  },

  async route(request, env, path) {
    if (path === "/") return page(200, "knotly relay. Open the address your teacher shows.");
    if (path === "/_health") return json(200, {ok: true});
    if (path === "/_tunnel/open" && request.method === "POST") {
      const who = request.headers.get("CF-Connecting-IP") || "?";
      if (env.OPEN_LIMIT && !(await env.OPEN_LIMIT.limit({key: who})).success)
        return json(429, {error: "too many classes opened; wait a minute"});
      const day = await env.CLASSES.get(env.CLASSES.idFromName("gate-" + new Date().toISOString().slice(0, 10))).take(num(env.DAY_CLASSES, 12));
      if (!day) return json(429, {error: "this relay has opened its classes for today; try again tomorrow or use your own relay"});
      for (let i = 0; i < 3; i++) {
        const code = random(6, CHARS), secret = random(32, CHARS);
        if (await stub(env, code).open(secret)) return json(200, {code, secret});
      }
      return json(503, {error: "no free class code"});
    }
    let code = null;
    if (path === "/_tunnel/poll" || path === "/_tunnel/close") code = request.headers.get("X-Tunnel-Code");
    else if (path.startsWith("/c/")) code = path.split("/")[2];
    if (!code || !/^[A-Z2-9]{6}$/.test(code)) return path.startsWith("/c/") ? page(404, "This class is not running.") : text(404, "not found");
    return stub(env, code).fetch(request);
  }
};

export class Class extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.used = 0; this.hourStart = Date.now(); this.hourUsed = 0; this.opened = 0;
    this.queue = []; this.waiting = new Map(); this.wake = null; this.pollId = 0; this.lastPoll = Date.now(); this.secret = null;
    ctx.blockConcurrencyWhile(async () => { this.secret = (await ctx.storage.get("secret")) || null; });
  }

  // the gate of one day: how many classes this relay opens (stored under a name of its own, no class data)
  async take(max) {
    this.opened = (await this.ctx.storage.get("n")) || 0;
    if (this.opened >= max) return false;
    await this.ctx.storage.put("n", ++this.opened);
    await this.ctx.storage.setAlarm(Date.now() + 36 * 3600 * 1000);
    return true;
  }

  over() {                                           // true when the class has used its budget
    const now = Date.now();
    if (now - this.hourStart >= 3600000) { this.hourStart = now; this.hourUsed = 0; }
    this.used++; this.hourUsed++;
    return this.used > num(this.env.CLASS_TOTAL, 30000) || this.hourUsed > num(this.env.CLASS_HOUR, 12000);
  }

  async open(secret) {
    if (this.secret) return false;
    this.secret = secret; this.lastPoll = Date.now();
    await this.ctx.storage.put("secret", secret);
    await this.ctx.storage.setAlarm(Date.now() + EXPIRE);
    return true;
  }

  async alarm() {
    if (!this.secret) { await this.ctx.storage.deleteAll(); return; }      // an old gate is removed
    if (Date.now() - this.lastPoll >= EXPIRE) await this.end();
    else await this.ctx.storage.setAlarm(this.lastPoll + EXPIRE);
  }

  async end() {
    for (const p of [...this.queue, ...this.waiting.values()]) p.answer(text(503, "The class has ended."));
    this.queue = []; this.waiting.clear(); this.secret = null;
    if (this.wake) this.wake();
    await this.ctx.storage.deleteAlarm();
    await this.ctx.storage.deleteAll();
  }

  async fetch(request) {
    const url = new URL(request.url), path = url.pathname;
    if (path.startsWith("/c/")) return this.forward(request, url);
    const mine = this.secret && same(request.headers.get("X-Tunnel-Secret"), this.secret);
    if (path === "/_tunnel/close") { if (mine) await this.end(); return json(200, {}); }
    if (!mine) return json(404, {error: "no such class"});
    return this.poll(request, url.searchParams.get("wait") === "0");
  }

  async poll(request, quick) {
    this.lastPoll = Date.now();
    const raw = await bodyText(request, MAX_ANSWERS);
    if (raw === null) return json(413, {error: "too large"});
    let answers = [];
    try { answers = JSON.parse(raw || "{}").responses || []; } catch (e) { answers = []; }
    if (!Array.isArray(answers)) answers = [];
    for (const a of answers) {
      if (!a || typeof a !== "object") continue;
      const p = this.waiting.get(String(a.id));
      if (!p) continue;
      this.waiting.delete(p.id);
      p.answer(answerOf(a));
    }
    if (quick) return json(200, {requests: []});     // wait=0 only looks whether the class is there and takes no request
    const number = ++this.pollId;
    if (this.wake) this.wake();                      // an older poll that is still waiting steps aside
    let mine = null;
    if (!this.queue.length && this.secret) await new Promise(done => {
      const timer = setTimeout(done, POLL_WAIT);
      mine = () => { clearTimeout(timer); done(); };
      this.wake = mine;
    });
    if (this.wake === mine) this.wake = null;          // not the wake-up of a newer poll
    if (number === this.pollId && this.queue.length) await new Promise(done => setTimeout(done, BATCH));
    this.lastPoll = Date.now();
    if (number !== this.pollId) return json(200, {requests: []});      // a newer poll has taken over: it gets the requests
    const out = this.queue.splice(0);
    for (const p of out) this.waiting.set(p.id, p);
    return json(200, {requests: out.map(p => p.request)});
  }

  async forward(request, url) {
    if (request.method !== "GET" && request.method !== "POST") return text(405, "not allowed");
    const body = request.method === "POST" ? await bodyText(request, MAX_BODY) : "";
    if (body === null) return text(413, "too large");
    if (!this.secret) return page(404, "This class is not running (any more). Check the address your teacher shows.");
    if (this.queue.length + this.waiting.size >= MAX_WAITING) return text(503, "busy, try again");
    if (this.over()) return text(429, "This class has used its share of the free relay for now. Please tell your teacher.");
    const id = random(16, CHARS);
    return new Promise(done => {
      const p = {id, request: {id, method: request.method, path: url.pathname, query: url.search.slice(1),
                               type: request.headers.get("Content-Type") || "", body}};
      const timer = setTimeout(() => {
        this.queue = this.queue.filter(q => q !== p); this.waiting.delete(id);
        done(text(504, "The teacher's computer did not answer."));
      }, ANSWER_WAIT);
      p.answer = response => { clearTimeout(timer); done(response); };
      this.queue.push(p);
      if (this.wake) this.wake();
    });
  }
}
