// Pure graph logic. No DOM access: everything here runs under `node --test`.
// A graph is { nodes: number[], edges: [a, b][] } (undirected, a !== b).

export function makeGraph(nodeIds, edges) {
  return { nodes: [...nodeIds], edges: edges.map(([a, b]) => [a, b]) };
}

export const edgeKey = (a, b) => (a < b ? `${a}-${b}` : `${b}-${a}`);

export function adjacency(graph) {
  const adj = new Map(graph.nodes.map((id) => [id, new Set()]));
  for (const [a, b] of graph.edges) {
    adj.get(a).add(b);
    adj.get(b).add(a);
  }
  return adj;
}

export function hasEdge(graph, a, b) {
  const k = edgeKey(a, b);
  return graph.edges.some(([x, y]) => edgeKey(x, y) === k);
}

export function neighbours(graph, id) {
  return [...(adjacency(graph).get(id) ?? [])].sort((a, b) => a - b);
}

export function degrees(graph) {
  const adj = adjacency(graph);
  return new Map(graph.nodes.map((id) => [id, adj.get(id).size]));
}

/** Remove a node and all its incident ties. Returns a new graph. */
export function removeNode(graph, id) {
  return {
    nodes: graph.nodes.filter((n) => n !== id),
    edges: graph.edges.filter(([a, b]) => a !== id && b !== id),
  };
}

/**
 * Validate a proposed new tie. Returns { ok: true } or { ok: false, reason }.
 * reason: 'self' | 'missing-node' | 'existing'
 */
export function checkNewTie(graph, a, b) {
  if (a === b) return { ok: false, reason: 'self' };
  if (!graph.nodes.includes(a) || !graph.nodes.includes(b)) return { ok: false, reason: 'missing-node' };
  if (hasEdge(graph, a, b)) return { ok: false, reason: 'existing' };
  return { ok: true };
}

/** Add a tie if valid; otherwise return the same graph object unchanged. */
export function addTie(graph, a, b) {
  const check = checkNewTie(graph, a, b);
  if (!check.ok) return { graph, ...check };
  return { graph: { nodes: [...graph.nodes], edges: [...graph.edges, [a, b]] }, ok: true };
}

/** Connected components, largest first; each is a sorted array of ids. */
export function components(graph) {
  const adj = adjacency(graph);
  const seen = new Set();
  const out = [];
  for (const start of [...graph.nodes].sort((a, b) => a - b)) {
    if (seen.has(start)) continue;
    const comp = [];
    const queue = [start];
    seen.add(start);
    while (queue.length) {
      const v = queue.shift();
      comp.push(v);
      for (const w of adj.get(v)) if (!seen.has(w)) { seen.add(w); queue.push(w); }
    }
    out.push(comp.sort((a, b) => a - b));
  }
  return out.sort((x, y) => y.length - x.length || x[0] - y[0]);
}

export function componentOf(graph, id) {
  return components(graph).find((c) => c.includes(id)) ?? [];
}

/** Shortest path (array of ids) between a and b, or null if none. */
export function shortestPath(graph, a, b) {
  const adj = adjacency(graph);
  if (!adj.has(a) || !adj.has(b)) return null;
  const prev = new Map([[a, null]]);
  const queue = [a];
  while (queue.length) {
    const v = queue.shift();
    if (v === b) break;
    for (const w of [...adj.get(v)].sort((x, y) => x - y)) {
      if (!prev.has(w)) { prev.set(w, v); queue.push(w); }
    }
  }
  if (!prev.has(b)) return null;
  const path = [];
  for (let v = b; v !== null; v = prev.get(v)) path.unshift(v);
  return path;
}

/**
 * Brandes betweenness for an undirected, unweighted graph.
 * Each unordered pair counted once (same convention as nwbetween / igraph).
 */
export function betweenness(graph) {
  const adj = adjacency(graph);
  const cb = new Map(graph.nodes.map((id) => [id, 0]));
  for (const s of graph.nodes) {
    const stack = [];
    const pred = new Map(graph.nodes.map((id) => [id, []]));
    const sigma = new Map(graph.nodes.map((id) => [id, 0]));
    const dist = new Map(graph.nodes.map((id) => [id, -1]));
    sigma.set(s, 1);
    dist.set(s, 0);
    const queue = [s];
    while (queue.length) {
      const v = queue.shift();
      stack.push(v);
      for (const w of adj.get(v)) {
        if (dist.get(w) < 0) { dist.set(w, dist.get(v) + 1); queue.push(w); }
        if (dist.get(w) === dist.get(v) + 1) { sigma.set(w, sigma.get(w) + sigma.get(v)); pred.get(w).push(v); }
      }
    }
    const delta = new Map(graph.nodes.map((id) => [id, 0]));
    while (stack.length) {
      const w = stack.pop();
      for (const v of pred.get(w)) {
        delta.set(v, delta.get(v) + (sigma.get(v) / sigma.get(w)) * (1 + delta.get(w)));
      }
      if (w !== s) cb.set(w, cb.get(w) + delta.get(w));
    }
  }
  for (const [k, v] of cb) cb.set(k, v / 2); // undirected: each pair seen twice
  return cb;
}

/** Betweenness divided by the number of pairs not involving the node: (n-1)(n-2)/2. */
export function normalisedBetweenness(graph) {
  const n = graph.nodes.length;
  const pairs = ((n - 1) * (n - 2)) / 2;
  return new Map([...betweenness(graph)].map(([k, v]) => [k, pairs ? v / pairs : 0]));
}

/** Nodes whose removal increases the number of components. */
export function articulationPoints(graph) {
  const base = components(graph).length;
  return graph.nodes.filter((id) => components(removeNode(graph, id)).length > base).sort((a, b) => a - b);
}

/** Sort ids by a score map, descending, ties broken by id. */
export function ranking(scores) {
  return [...scores].sort((x, y) => y[1] - x[1] || x[0] - y[0]).map(([id, v]) => ({ id, value: v }));
}

/**
 * Simultaneous message spread. At round 0 only `seeds` know. In each round
 * every student who first heard the message in the previous round tells all
 * neighbours. Returns one entry per round 0..rounds:
 *   { round, newly: id[], informed: id[] (cumulative), count }
 */
export function simulateSpread(graph, seeds, rounds) {
  const adj = adjacency(graph);
  const validSeeds = [...new Set(seeds)].filter((s) => adj.has(s)).sort((a, b) => a - b);
  const informed = new Set(validSeeds);
  let frontier = validSeeds;
  const history = [{ round: 0, newly: [...validSeeds], informed: [...validSeeds], count: validSeeds.length }];
  for (let r = 1; r <= rounds; r++) {
    const next = new Set();
    for (const v of frontier) for (const w of adj.get(v)) if (!informed.has(w)) next.add(w);
    const newly = [...next].sort((a, b) => a - b);
    newly.forEach((id) => informed.add(id));
    frontier = newly;
    history.push({ round: r, newly, informed: [...informed].sort((a, b) => a - b), count: informed.size });
  }
  return history;
}

/**
 * Summarise an outreach run: who was missed, and the "stopping edges" — ties
 * from an informed student to a missed one that the message would have crossed
 * next round.
 */
export function outreachSummary(graph, history) {
  const last = history[history.length - 1];
  const informed = new Set(last.informed);
  const missed = graph.nodes.filter((id) => !informed.has(id)).sort((a, b) => a - b);
  const stopEdges = graph.edges.filter(([a, b]) => informed.has(a) !== informed.has(b));
  return { reachedAll: missed.length === 0, missed, stopEdges, count: last.count, total: graph.nodes.length };
}

/** Multi-source BFS: Map id -> number of ties from the nearest source (unreachable ids absent). */
export function distancesFrom(graph, sources) {
  const adj = adjacency(graph);
  const dist = new Map();
  const queue = [];
  for (const s of sources) if (adj.has(s) && !dist.has(s)) { dist.set(s, 0); queue.push(s); }
  while (queue.length) {
    const v = queue.shift();
    for (const w of adj.get(v)) if (!dist.has(w)) { dist.set(w, dist.get(v) + 1); queue.push(w); }
  }
  return dist;
}

/** Closed neighbourhood overlap for a pair of seeds: used for the one-round debrief. */
export function pairCoverage(graph, a, b) {
  const adj = adjacency(graph);
  const na = new Set([a, ...adj.get(a)]);
  const nb = new Set([b, ...adj.get(b)]);
  const union = new Set([...na, ...nb]);
  const overlap = [...na].filter((x) => nb.has(x)).sort((x, y) => x - y);
  return { degreeA: adj.get(a).size, degreeB: adj.get(b).size, reachOne: union.size, overlap };
}

/** All unordered seed pairs that inform everyone within `rounds`. */
export function winningPairs(graph, rounds) {
  const out = [];
  const ids = [...graph.nodes].sort((a, b) => a - b);
  for (let i = 0; i < ids.length; i++)
    for (let j = i + 1; j < ids.length; j++) {
      const h = simulateSpread(graph, [ids[i], ids[j]], rounds);
      if (h[h.length - 1].count === ids.length) out.push([ids[i], ids[j]]);
    }
  return out;
}
