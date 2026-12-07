// Game state and transitions. Pure functions: (state, ...args) -> new state.
// The UI renders from state; nothing here touches the DOM.
import { NODES, EDGES, DROPOUT_ID, DEADLINE_ROUNDS } from './network.js';
import { makeGraph, removeNode, addTie, checkNewTie, components, simulateSpread, outreachSummary } from './graph.js';

export const originalGraph = () => makeGraph(NODES.map((n) => n.id), EDGES);
export const droppedGraph = () => removeNode(originalGraph(), DROPOUT_ID);

export function initialState() {
  return {
    stage: 1, // 1 | 2 | 3 | 4 (4 = mission debrief)
    // Stage 1
    selection: [],
    prediction: null,
    deadline: DEADLINE_ROUNDS,
    run: null, // { seeds, deadline, history, step, prediction, graph: 'original'|'repaired' }
    attempts: [], // { seeds, deadline, count, total, reachedAll, prediction }
    stage1Pair: null, // last pair run with the two-round deadline
    stage1Won: false,
    oneRoundTried: false,
    // Stage 2
    s2Prediction: null, // 'connected' | 'two' | 'more'
    s2Revealed: false,
    // Stage 3
    pick: [], // up to two ids for the proposed tie
    tie: null, // confirmed new tie [a, b]
    tieAttempts: [], // { tie, componentsAfter, reconnected }
    reconnected: false,
    replaySeeds: null, // seeds for the stage-3 replay (Nia replaced if needed)
    replay: null, // run on the repaired graph
    message: null, // { kind: 'info'|'warn'|'ok', text }
  };
}

const clone = (s) => structuredClone(s);

/** The graph the player is currently looking at. */
export function currentGraph(state) {
  if (state.stage === 1) return originalGraph();
  if (state.stage === 2) return state.s2Revealed ? droppedGraph() : originalGraph();
  if (state.stage === 3) return repairedGraph(state);
  return originalGraph(); // debrief: the original network, as analysed in Stata
}

export function repairedGraph(state) {
  const g = droppedGraph();
  return state.tie ? addTie(g, state.tie[0], state.tie[1]).graph : g;
}

// ---------- Stage 1 ----------

export function toggleSeed(state, id) {
  const s = clone(state);
  if (s.selection.includes(id)) s.selection = s.selection.filter((x) => x !== id);
  else if (s.selection.length < 2) s.selection = [...s.selection, id];
  else {
    s.message = { kind: 'info', text: 'You can brief two students. Deselect one first.' };
    return s;
  }
  s.message = null;
  s.run = null; // editing the selection clears the shown run
  return s;
}

export function setPrediction(state, value) {
  const s = clone(state);
  const n = Number(value);
  s.prediction = value === null || value === '' || !Number.isFinite(n) ? null : Math.max(0, Math.min(13, Math.round(n)));
  return s;
}

export function setDeadline(state, rounds) {
  const s = clone(state);
  s.deadline = rounds === 1 ? 1 : DEADLINE_ROUNDS;
  s.run = null;
  return s;
}

export function runOutreach(state) {
  if (state.selection.length !== 2) return state;
  const s = clone(state);
  const g = originalGraph();
  const history = simulateSpread(g, s.selection, s.deadline);
  const sum = outreachSummary(g, history);
  s.run = { seeds: [...s.selection], deadline: s.deadline, history, step: 0, prediction: s.prediction, graph: 'original' };
  s.attempts.push({ seeds: [...s.selection], deadline: s.deadline, count: sum.count, total: sum.total, reachedAll: sum.reachedAll, prediction: s.prediction });
  if (s.deadline === DEADLINE_ROUNDS) {
    s.stage1Pair = [...s.selection];
    if (sum.reachedAll) s.stage1Won = true;
  } else {
    s.oneRoundTried = true;
  }
  s.prediction = null;
  s.message = null;
  return s;
}

/** Move the visible round of the current run (stage 1 run or stage 3 replay). */
export function stepTo(state, step, which = 'run') {
  const r = state[which];
  if (!r) return state;
  const s = clone(state);
  s[which].step = Math.max(0, Math.min(r.history.length - 1, step));
  return s;
}

export function hintFor(state) {
  const twoRound = state.attempts.filter((a) => a.deadline === DEADLINE_ROUNDS && !a.reachedAll).length;
  if (twoRound === 0) return null;
  if (twoRound === 1) return 'Try placing your two starting students in different parts of the network.';
  if (twoRound === 2) return 'Two rounds means each starter covers everyone within two steps of them. Pick one starter for the left side and one for the right, so their two-step reaches don’t overlap.';
  return 'Look at the Film Society on the left and the Community Garden on the right. One well-connected starter on each side can cover the middle between them.';
}

// ---------- Stage transitions ----------

export function canAdvance(state) {
  if (state.stage === 1) return state.stage1Won && state.stage1Pair !== null;
  if (state.stage === 2) return state.s2Revealed;
  if (state.stage === 3) return state.reconnected && state.replay !== null;
  return false;
}

export function advance(state) {
  if (!canAdvance(state)) return state;
  const s = clone(state);
  s.stage += 1;
  s.message = null;
  s.run = null;
  if (s.stage === 3) {
    s.pick = [];
    s.replaySeeds = s.stage1Pair.filter((id) => id !== DROPOUT_ID);
  }
  return s;
}

/** Go back to an earlier stage to replay it. Later-stage state is reset. */
export function goToStage(state, stage) {
  if (stage >= state.stage || stage < 1) return state;
  const fresh = initialState();
  const s = clone(state);
  if (stage <= 2) {
    Object.assign(s, {
      pick: fresh.pick, tie: null, tieAttempts: [], reconnected: false, replaySeeds: null, replay: null,
    });
  }
  if (stage <= 1) Object.assign(s, { s2Prediction: null, s2Revealed: false });
  s.stage = stage;
  s.run = null;
  s.message = null;
  return s;
}

// ---------- Stage 2 ----------

export function predictSplit(state, choice) {
  if (state.s2Revealed) return state;
  const s = clone(state);
  s.s2Prediction = choice;
  return s;
}

export function revealDropout(state) {
  const s = clone(state);
  s.s2Revealed = true;
  return s;
}

// ---------- Stage 3 ----------

/** Click a student while choosing the introduction. */
export function pickForTie(state, id) {
  if (state.reconnected) return state;
  const s = clone(state);
  s.message = null;
  const g = repairedGraph(s);
  if (!g.nodes.includes(id)) {
    s.message = { kind: 'warn', text: 'Nia is no longer volunteering, so she can’t be introduced.' };
    return s;
  }
  if (s.pick.includes(id)) {
    s.pick = s.pick.filter((x) => x !== id);
    return s;
  }
  if (s.pick.length === 2) s.pick = [s.pick[1]];
  s.pick.push(id);
  if (s.pick.length === 2) {
    const chk = checkNewTie(g, s.pick[0], s.pick[1]);
    if (!chk.ok) {
      s.message = { kind: 'warn', text: chk.reason === 'existing' ? 'These two already know each other. Choose a pair without a tie.' : 'Choose two different students.' };
    }
  }
  return s;
}

export function previewTie(state) {
  if (state.pick.length !== 2) return null;
  const [a, b] = state.pick;
  return checkNewTie(repairedGraph(state), a, b).ok ? [a, b] : null;
}

/** Confirm the previewed tie. Invalid ties leave the graph unchanged. */
export function confirmTie(state) {
  const proposed = previewTie(state);
  if (!proposed || state.reconnected) return state;
  const s = clone(state);
  const before = droppedGraph();
  const { graph: after, ok } = addTie(before, proposed[0], proposed[1]);
  if (!ok) return state;
  const comps = components(after);
  const reconnected = comps.length === 1;
  s.tieAttempts.push({ tie: proposed, componentsAfter: comps.map((c) => c.length), reconnected });
  s.tie = proposed;
  s.reconnected = reconnected;
  s.pick = [];
  return s;
}

/** Undo a tie that did not reconnect the network, to try again. */
export function retryTie(state) {
  if (state.reconnected) return state;
  const s = clone(state);
  s.tie = null;
  s.pick = [];
  s.message = null;
  return s;
}

/** In stage 3, choose a replacement starter when Nia was in the stage-1 pair. */
export function toggleReplaySeed(state, id) {
  if (!state.reconnected || id === DROPOUT_ID) return state;
  const s = clone(state);
  if (s.replaySeeds.includes(id)) s.replaySeeds = s.replaySeeds.filter((x) => x !== id);
  else if (s.replaySeeds.length < 2) s.replaySeeds.push(id);
  s.replay = null;
  return s;
}

export function runReplay(state) {
  if (!state.reconnected || !state.replaySeeds || state.replaySeeds.length !== 2) return state;
  const s = clone(state);
  const g = repairedGraph(s);
  const history = simulateSpread(g, s.replaySeeds, DEADLINE_ROUNDS);
  s.replay = { seeds: [...s.replaySeeds], deadline: DEADLINE_ROUNDS, history, step: 0, graph: 'repaired' };
  return s;
}

export function restart() {
  return initialState();
}
