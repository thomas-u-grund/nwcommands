"""Independent reference for nwtpath, betweenness: brute-force enumeration of all time-respecting contact sequences.

For every ordered pair (s, t) the paths that arrive at t first and, among those, have the fewest steps are collected;
the betweenness of a node is the sum over the pairs of the share of these paths on which it is an inner node (halved for
undirected networks). A path leaves a node at the earliest `delta` (> 0) after the arrival of the previous step.
Writes betw_contacts.csv and betw_expected.csv next to this file.   python3 make_betw_fixture.py
"""
import csv, os, random
from collections import defaultdict

here = os.path.dirname(os.path.abspath(__file__))
random.seed(1207)


def betweenness(n, contacts, directed, t0, t1, delta):
    cs = [(i, j, t) for (i, j, t) in contacts if i != j and t >= t0 and t < t1]
    if not directed:
        cs = cs + [(j, i, t) for (i, j, t) in cs]
    out = defaultdict(list)
    for c in cs:
        out[c[0]].append(c)
    bet = [0.0] * (n + 1)
    for s in range(1, n + 1):
        best = {}  # t -> [arrival, steps, list of paths (tuple of inner nodes)]

        def dfs(node, avail, steps, inner):
            for (i, j, t) in out[node]:
                if t >= avail:
                    arr = t + delta
                    if j != s:
                        b = best.get(j)
                        if b is None or (arr, steps + 1) < (b[0], b[1]):
                            best[j] = [arr, steps + 1, [tuple(inner)]]
                        elif (arr, steps + 1) == (b[0], b[1]):
                            b[2].append(tuple(inner))
                    if steps + 1 < n:  # a path with a node twice is never one with the fewest steps
                        dfs(j, arr, steps + 1, inner + [j])
        dfs(s, t0, 0, [])
        for tgt, (arr, steps, paths) in best.items():
            for p in paths:
                for v in set(p):
                    if v != tgt:
                        bet[v] += 1.0 / len(paths)
    if not directed:
        bet = [b / 2 for b in bet]
    return bet[1:]


rows_c, rows_e = [], []
cases = [(1, 7, 18, True, 1.0), (2, 7, 18, False, 1.0), (3, 8, 24, False, 0.5), (4, 8, 22, True, 2.0),
         (5, 9, 30, False, 1.0), (6, 9, 26, True, 0.5)]
for cid, n, m, directed, delta in cases:
    contacts = set()
    while len(contacts) < m:
        i, j = random.randint(1, n), random.randint(1, n)
        if i != j:
            if not directed and i > j:  # one tie per unordered pair and time in an undirected network
                i, j = j, i
            contacts.add((i, j, random.randint(1, 8)))
    contacts = sorted(contacts)
    t0 = 1 if cid != 3 else 2
    t1 = 100 if cid != 5 else 7
    for (i, j, t) in contacts:
        rows_c.append([cid, int(directed), n, delta, t0, t1, i, j, t])
    for v, b in enumerate(betweenness(n, contacts, directed, t0, t1, delta), 1):
        rows_e.append([cid, v, repr(b)])
with open(os.path.join(here, "betw_contacts.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["case", "directed", "n", "delta", "t0", "t1", "tail", "head", "t"])
    w.writerows(rows_c)
with open(os.path.join(here, "betw_expected.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["case", "node", "betw"])
    w.writerows(rows_e)
print(len(rows_c), "contacts", len(rows_e), "betweenness values")
