# nwstats: the anonymous install counter of nwinstall

`nwinstall` sends one request when a download install has finished:
`https://nwstats.knotly.workers.dev/p?v=<version>&k=<kind>&s=<new|update>&os=<os>&st=<Stata version>`.
The Worker (`worker.js`) adds one to the row of the day and this combination of values in a D1 table (`schema.sql`).
Values that do not match the expected form are stored as `other`. It keeps no IP address, no identifier and no log of requests
(`observability` is off); the answer is always empty. Cloudflare handles the IP address while the connection is open; the code never reads it.

Read the totals (owner only): `curl -H "Authorization: Bearer <token>" https://nwstats.knotly.workers.dev/stats` (all rows), or `/stats?by=day|version|kind|state|os|stata`.
The token is the secret `STATS_TOKEN` of the Worker; it is not in the repository.

Set up (once): `npx wrangler d1 create nwstats --location weur`, put the `database_id` into `wrangler.toml`,
`npx wrangler d1 execute nwstats --remote --file schema.sql`, `npx wrangler secret put STATS_TOKEN`, `npx wrangler deploy`.

Users switch it off with `noping`, `global NW_NOPING 1` or `DO_NOT_TRACK=1` (`help nwinstall`, section Privacy).
