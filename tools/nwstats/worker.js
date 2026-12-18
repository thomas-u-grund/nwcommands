// nwstats: an anonymous install counter for nwinstall.
// What it keeps: one number per day, nwcommands version, kind of install, operating system and Stata version.
// What it does not keep: IP addresses, identifiers, cookies, headers, or any log of requests.
// (Cloudflare handles the connection and sees the IP address while it is open; this code never reads or stores it.)

const KINDS = new Set(["all", "everything", "models", "update", "parts"]);
const STATES = new Set(["new", "update"]);          // first installation, or the core was there already
const SYSTEMS = new Set(["Windows", "MacOSX", "Unix"]);

const day = () => new Date().toISOString().slice(0, 10);
const clean = (x, re, max) => (typeof x === "string" && x.length <= max && re.test(x)) ? x : "other";

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (u.pathname === "/p" && (req.method === "GET" || req.method === "HEAD")) {
      const v = clean(u.searchParams.get("v"), /^[0-9]{1,3}(\.[0-9]{1,3}){1,3}$/, 16);
      const k = KINDS.has(u.searchParams.get("k")) ? u.searchParams.get("k") : "other";
      const s = STATES.has(u.searchParams.get("s")) ? u.searchParams.get("s") : "other";
      const os = SYSTEMS.has(u.searchParams.get("os")) ? u.searchParams.get("os") : "other";
      const st = clean(u.searchParams.get("st"), /^[0-9]{1,2}(\.[0-9])?$/, 4);
      try {
        await env.DB.prepare(
          "INSERT INTO installs (day, version, kind, state, os, stata, n) VALUES (?1, ?2, ?3, ?4, ?5, ?6, 1) " +
          "ON CONFLICT (day, version, kind, state, os, stata) DO UPDATE SET n = n + 1"
        ).bind(day(), v, k, s, os, st).run();
      } catch (e) { /* a failing counter must never matter to anybody */ }
      return new Response(null, {status: 204, headers: {"Cache-Control": "no-store"}});
    }
    if (u.pathname === "/stats") {                       // for the owner: Authorization: Bearer <token>
      const ok = env.STATS_TOKEN && req.headers.get("Authorization") === "Bearer " + env.STATS_TOKEN;
      if (!ok) return new Response("Not found", {status: 404});
      const by = {day: "day", version: "version", kind: "kind", state: "state", os: "os", stata: "stata"}[u.searchParams.get("by")];
      const rows = by
        ? await env.DB.prepare(`SELECT ${by} AS "key", SUM(n) AS installs FROM installs GROUP BY ${by} ORDER BY ${by === "day" ? "day DESC" : "installs DESC"} LIMIT 400`).all()
        : await env.DB.prepare("SELECT day, version, kind, state, os, stata, n FROM installs ORDER BY day DESC LIMIT 1000").all();
      const total = await env.DB.prepare("SELECT COALESCE(SUM(n), 0) AS installs FROM installs").first();
      return new Response(JSON.stringify({total: total.installs, rows: rows.results}, null, 1), {headers: {"Content-Type": "application/json", "Cache-Control": "no-store"}});
    }
    return new Response("nwstats: an anonymous install counter for nwcommands. See https://github.com/thomas-u-grund/nwcommands", {status: 200, headers: {"Content-Type": "text/plain"}});
  }
};
