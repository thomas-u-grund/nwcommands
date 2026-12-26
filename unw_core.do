clear mata

*! version 1.0.0  02oct2015

/*
!! low level Mata functions for nwcommands 
*/

/* -------------------------------------------------------------------- */
//!! require a Stata version change before release
version 12



set matastrict on
	
local NWVersion	1

/* -------------------------------------------------------------------- */
					/* Shorthands for types		*/
local RS	real scalar
local RR	real rowvector
local RC	real colvector
local RM	real matrix

local SS	string scalar
local SR	string rowvector
local SC	string colvector
local SM	string matrix
local BOOL	real scalar

/* -------------------------------------------------------------------- */
					/* Derived types 		*/
local 	True	1
local 	False	0

//!! more derived types

/* -------------------------------------------------------------------- */

unw_defs

/*					
local 	vxNWs		nws
local 	vxNWsdef	nws_def
local 	vxNWsder	nws_der		
local 	vxNWdef		nw_def	*/	


local 	NWs			`vxNWs'
local 	NWsdef		`vxNWsdef'
local 	NWsder		`vxNWsder'
local 	NWdef		`vxNWdef'

/* -------------------------------------------------------------------- */
					/* constants			*/
local 	cDftNWpef	"network_"	//default network name pefix
local 	cDftNodepef	"net"		//default node name prefix

/* -------------------------------------------------------------------- */
					/* Error codes			*/
local 	errNWsCreate	480		
local 	errNodeDupName	481	
local 	errNWsNotFound	482		
local 	errNWsExists	483	

/* -------------------------------------------------------------------- */
					/* Utilities			*/
mata:


class priorityQueue {
	real matrix queue
	real matrix positions
	real scalar counter
	
	void insert()
	real matrix removeMin()
	real matrix removeIndex()
	real matrix removePosition()
	void init()
	real scalar isEmpty()
	void changeKey()
	void changeKeyIndex()
	void show()
	void swapPositions()
	void bubbleUp()
	void bubbleDown()
	void new()
}

void priorityQueue::changeKeyIndex(real scalar index, real scalar newKey){
	real scalar pos 

	if (newKey != . ){
		if (positions[index] == .) {
			queue = queue, (newKey\index)
			positions[index] = cols(queue)
			bubbleUp(cols(queue))
		}
		else if (index < cols(positions)) {
			pos = positions[index]
			changeKey(pos, newKey)
			bubbleUp(pos)
		}
	}
}

void priorityQueue::new(){
	this.init()
	counter = 0
}

void priorityQueue::swapPositions(real scalar a, real scalar b){
	
	real scalar indexA, indexB, p
	real matrix temp
	
	if (a <= cols(queue) & b <= cols(queue) & a != b) {

		indexA = queue[2,a]
		indexB = queue[2,b]
		temp = queue[.,a]
		queue[.,a] = queue[.,b]
		queue[.,b] = temp
		p = positions[indexA]
		positions[indexA] = positions[indexB]
		positions[indexB] = p
	}
}

void priorityQueue::bubbleUp(real scalar pos){
	
	real scalar p, parent, parentKey, key, index, parentIndex
	real matrix temp
	
	parent = trunc(pos / 2)
	if (parent == 0) {
		parent = 1
	}
	parentIndex = queue[2,parent]
	parentKey = queue[1,parent]
	
	key = queue[1,pos]
	index = queue[2, pos]

	// Bubble up
	if (key < parentKey & parent != pos ) {
		swapPositions(pos, parent)
		bubbleUp(parent)
	}
}

void priorityQueue::bubbleDown(real scalar pos){
	
	real scalar p, child1, child2, child1Key, child2Key, key, index, child1Index, child2Index, childMinKey, childMin
	real matrix temp
	
	if (pos < cols(queue)) {
	child1 = pos * 2
	child2 = pos * 2 + 1
	child1Key = .
	child2Key = .
	child1Index = .
	child2Index = .

	if (cols(queue) >= child1){
		child1Key = queue[1,child1]
		child1Index = queue[2,child1]
	}
	if (cols(queue) >= child2){
		child2Key = queue[1,child2]
		child2Index = queue[2,child2]
	}
	childMinKey = min((child1Key, child2Key))
	childMin = child1
	if (childMinKey == child2Key) {
		childMin = child2
	}
	
	key = queue[1,pos]
	index = queue[2,pos]

	// Bubble down
	if (key > child1Key & key < child2Key) {
		swapPositions(pos, childMin)
		bubbleDown(childMin)
	}
	else if (key >= child1Key) {
		swapPositions(pos, child1)
		bubbleDown(child1)
	}
	else if (key > child2Key) {
		swapPositions(pos, child2)
		bubbleDown(child2)
	}
	}
}


void priorityQueue::show(){
	"Queue"
	queue
	"Positions"
	positions
}


void priorityQueue::changeKey(real scalar pos, real scalar newKey){
	real matrix temp
	
	temp = queue[1,pos]
	queue[1,pos] = newKey
	if (newKey < temp) {
		bubbleUp(pos)
		bubbleUp(pos)
	}
	else {
		bubbleDown(pos)
		bubbleDown(pos)
	}
}

void priorityQueue::init(){
	queue = J(2,0,.)
	counter = 0
	positions = J(1,0,.)
}

real scalar priorityQueue::isEmpty(){
	return(cols(queue) < 1)
}

void priorityQueue::insert(real scalar newEntry){	
	
	counter = counter + 1

	// Add new entry at the end of the list
	queue = queue, (newEntry\ (counter))
	positions = positions, ((cols(queue) ))
	
	// Check position of newEntry
	real scalar k, parent
	real matrix temp
	k = cols(queue)
	parent = trunc(k / 2 )
	if (parent == 0) {
		parent = 1
	}

	// If necessary bubbleUp the newEntry
	while (queue[1,k] < queue[1,parent] & parent != k){
		bubbleUp(k)
		k = parent
		parent = trunc(k / 2)
		if (parent == 0) {
			parent = 1
		}
	}	
}


real matrix priorityQueue::removeMin(){
	real matrix temp, p, c
	
	temp = J(2,1,.)
	if (isEmpty() == 0) {
		p = queue[2,1]
		temp = queue[.,1]
		c = cols(queue)
		if (c > 1) {
			swapPositions(1, c)
			queue = queue[,(1..(c-1))]
			if (isEmpty() == 0){
				bubbleDown(2)
				bubbleDown(1)
			}
		}
		else {
			queue = J(2,0,.)
		}	
		positions[p] = .
	}
	return(temp)
}

real matrix priorityQueue::removePosition(real scalar pos){
	real matrix temp
	
	temp = J(2,1,.)
	if (isEmpty() == 0  & pos <= cols(queue)) {
		temp = queue[.,pos]
		swapPositions(pos, cols(queue))
		positions[queue[2,cols(queue)]] = .
		queue = queue[,(1..(cols(queue)-1))]
		if (pos < cols(queue)) {
			bubbleDown(pos)
			bubbleUp(pos)
		}
	}
	return(temp)
}

real matrix priorityQueue::removeIndex(real scalar index){
	real matrix temp, pos
	
	temp = J(2,1,.)
	if (isEmpty() == 0  & index <= cols(positions)) {
		pos = positions[index]
		temp = queue[.,pos]
		swapPositions(pos, cols(queue))
		positions[queue[2,cols(queue)]] = .
		queue = queue[,(1..(cols(queue)-1))]
		if (pos < cols(queue)) {
			bubbleDown(pos)
			bubbleUp(pos)
		}
	}
	return(temp)
}


/* 
	Find the first index of matching string 
*/
real scalar first_index_match(string vector src, string scalar t)
{
	real scalar i, dim
	if (cols(src) == 0 | rows(src) == 0){
		return(0)
	}
	dim = rows(src)*cols(src)
	for(i=1; i<=dim; i++){
		if(src[i]==t) {
			return(i)
		}
	}
	return(0)
}

/*
	Build a two-mode "1"/"2" mode vector, one entry per node in
	nodenames' own order, by testing label membership in group1labels -
	NOT by node position. Used by nw2fromedge (see its own comment for
	why position-based assignment is wrong: nodes are numbered by
	sorting the combined label set of both edgelist variables together,
	so a mode-1 and a mode-2 label can land at adjacent node indices).
*/
string colvector modes_from_labels(string rowvector nodenames, string colvector group1labels)
{
	real scalar n, i
	string colvector result
	n = cols(nodenames)
	result = J(n, 1, "2")
	for(i=1; i<=n; i++){
		if (first_index_match(group1labels, nodenames[i]) > 0) {
			result[i] = "1"
		}
	}
	return(result)
}

/*
	Build an n x n real matrix of per-edge values (time/start/end),
	missing (.) everywhere else, by resolving each row's own node
	LABELS to indices - not position - exactly the same reasoning as
	modes_from_labels() above (see nw2fromedge.ado's own comment): the
	underlying network's node order is not something a caller can
	assume matches the original data's row order. Shared by nwset's
	time()/interval() options - interval calls this twice (once for the
	start values, once for the end values) rather than needing a
	separate implementation.
*/
/*
	The same values as build_edge_value_matrix() as a list of the cells that have one: rows (ego, alter, value)
	sorted by ego, alter. A later row for the same pair replaces an earlier one (as the assignment into the
	matrix did); symmetric adds the cell (alter, ego). For large networks, where the n x n matrix does not fit.
*/
real matrix build_edge_value_triplets(string rowvector nodenames, string colvector lab1, string colvector lab2, real colvector tval, real scalar symmetric)
{
	real colvector i1, i2, keep, ego, alt, val, key, o, last
	real matrix T
	real scalar n, m

	n = cols(nodenames)
	i1 = nw_label_positions(nodenames, lab1)
	i2 = nw_label_positions(nodenames, lab2)
	keep = nw_which((i1 :> 0) :& (i2 :> 0))
	if (rows(keep) == 0) return(J(0, 3, 0))
	m = rows(keep)
	if (symmetric) {
		// row 2k-1: (i, j); row 2k: (j, i)
		ego = J(2 * m, 1, 0); alt = ego; val = ego
		ego[2 * (1::m) :- 1] = i1[keep]; alt[2 * (1::m) :- 1] = i2[keep]
		ego[2 * (1::m)] = i2[keep]; alt[2 * (1::m)] = i1[keep]
		val[2 * (1::m) :- 1] = tval[keep]; val[2 * (1::m)] = tval[keep]
	}
	else {
		ego = i1[keep]; alt = i2[keep]; val = tval[keep]
	}
	key = ego :* (n + 1) :+ alt
	o = order((key, (1::rows(key))), (1, 2))
	key = key[o]
	// the last row of every pair
	last = (rows(key) > 1 ? (key[|2 \ rows(key)|] :!= key[|1 \ rows(key)-1|]) \ 1 : 1)
	o = o[nw_which(last)]
	return((ego[o], alt[o], val[o]))
}

/*
	The times of a temporal network as a list with one row per observation: (ego, alter, time) for a snapshot
	network, (ego, alter, start, end) for an interval network (v2 the ends), sorted by ego, alter, time. A pair
	listed at several times keeps all of them, so that a tie can be present at wave 1, absent at wave 2 and present
	again at wave 3 (build_edge_value_triplets() keeps only the last row of a pair, which lost the earlier waves).
	Rows with a missing time or start, rows whose nodes are not in the network, and repeated identical rows are
	dropped; symmetric adds the row (alter, ego) of every row.
*/
real matrix build_edge_time_list(string rowvector nodenames, string colvector lab1, string colvector lab2, real colvector v1, real colvector v2, real scalar symmetric, | real colvector val)
{
	real colvector i1, i2, keep, id, o, last
	real matrix L, K
	real scalar interval, hasval, m, nk

	interval = (rows(v2) > 0)
	hasval = (args() > 6 ? rows(val) > 0 : 0)
	i1 = nw_label_positions(nodenames, lab1)
	i2 = nw_label_positions(nodenames, lab2)
	keep = nw_which((i1 :> 0) :& (i2 :> 0) :& (v1 :!= .))
	if (rows(keep) == 0) return(J(0, 3 + interval + hasval, 0))
	L = (i1[keep], i2[keep], v1[keep])
	if (interval) L = (L, v2[keep])
	if (symmetric) L = L \ (L[., 2], L[., 1], L[|1, 3 \ ., cols(L)|])
	if (!hasval) return(uniqrows(L))
	// with values: one row per pair and time (or interval); of repeated rows the last one of the data counts, as for
	// the ties of the network itself
	nk = cols(L)
	id = keep
	if (symmetric) id = id \ id
	K = (L, id, (symmetric ? val[keep] \ val[keep] : val[keep]))
	o = order(K, 1..(nk + 1))
	K = K[o, .]
	m = rows(K)
	if (m > 1) {
		last = rowsum(K[|1, 1 \ m - 1, nk|] :!= K[|2, 1 \ m, nk|]) :> 0 \ 1
		K = select(K, last)
	}
	return((K[., 1..nk], K[., nk + 2]))
}

/* the value of cell (el[k,1], el[k,2]) in the list T = (ego, alter, value) sorted by ego, alter; missing when there is none */
real colvector nw_triplet_values(real matrix T, real scalar n, real matrix el)
{
	real colvector kt, ke, k, isT, o, cnt, pos, res
	real scalar mt, me

	mt = rows(T)
	me = rows(el)
	res = J(me, 1, .)
	if (mt == 0 | me == 0) return(res)
	kt = T[., 1] :* (n + 1) :+ T[., 2]
	ke = el[., 1] :* (n + 1) :+ el[., 2]
	k = kt \ ke
	isT = J(mt, 1, 1) \ J(me, 1, 0)
	o = order((k, isT :== 0), (1, 2))
	cnt = runningsum(isT[o])
	pos = J(mt + me, 1, 0)
	pos[o] = cnt
	pos = pos[|mt + 1 \ mt + me|]
	res = J(me, 1, .)
	o = nw_which(pos :> 0)
	if (rows(o) == 0) return(res)
	o = o[nw_which(kt[pos[o]] :== ke[o])]
	if (rows(o) > 0) res[o] = T[pos[o], 3]
	return(res)
}

real matrix build_edge_value_matrix(string rowvector nodenames, string colvector lab1, string colvector lab2, real colvector tval, real scalar symmetric)
{
	real scalar n, k, i, j
	real matrix m
	real colvector i1, i2
	n = cols(nodenames)
	m = J(n, n, .)
	// the position of every label (the first match, as first_index_match() gives): looked up in a hash, not
	// searched for in the list of all nodes for every tie (200,000 ties x 20,000 nodes took minutes)
	i1 = nw_label_positions(nodenames, lab1)
	i2 = nw_label_positions(nodenames, lab2)
	for (k=1; k<=rows(lab1); k++){
		i = i1[k]
		j = i2[k]
		if (i > 0 & j > 0) {
			m[i,j] = tval[k]
			if (symmetric) m[j,i] = tval[k]
		}
	}
	return(m)
}

/* position (first match; 0 when absent) of every label of lab in the list of node names */
real colvector nw_label_positions(string vector names, string vector lab)
{
	transmorphic A
	real colvector pos
	real scalar k, nn

	A = asarray_create("string", 1)
	nn = rows(names) * cols(names)
	for (k = nn; k >= 1; k--) asarray(A, names[k], k)
	pos = J(rows(lab) * cols(lab), 1, 0)
	for (k = 1; k <= rows(pos); k++) {
		if (asarray_contains(A, lab[k])) pos[k] = asarray(A, lab[k])
	}
	return(pos)
}

/*
	Build an nevents x 4 (sender_id, receiver_id, eventtime, value) matrix by
	resolving each row's node LABELS to indices - the eventtime
	temporal-type counterpart to build_edge_value_matrix() above, kept
	separate rather than reusing it since events are never folded into
	an n x n edge-shaped matrix at all (see NWdef's own `eventlist'
	field comment). Column 4 is the value of the event (the third
	variable of `nwset ego alter value, eventtime()'); 1 when the event
	data have no value variable (vval not given or empty). The event
	models use it as the increment of the tie, as goldfish does.
*/
real matrix build_eventlist(string rowvector nodenames, string colvector lab1, string colvector lab2, real colvector tval, | real colvector vval)
{
	real scalar nevents, k
	real matrix ev
	nevents = rows(lab1)
	ev = J(nevents, 4, 1)
	ev[., 1] = nw_label_positions(nodenames, lab1)
	ev[., 2] = nw_label_positions(nodenames, lab2)
	ev[., 3] = tval
	if (args() >= 5) {
		if (rows(vval) == nevents & nevents > 0) ev[., 4] = vval
	}
	// every event needs a sender, a receiver and a time (nwset checks the data first; this keeps index 0, which
	// the event models cannot use, out of every event list)
	k = sum((ev[., 1] :== 0) :| (ev[., 2] :== 0))
	if (k > 0) {
		errprintf("%s event(s) have a sender or receiver that is not a node of the network\n", strofreal(k))
		exit(416)
	}
	k = missing(ev[., 3])
	if (k > 0) {
		errprintf("%s event(s) have a missing event time\n", strofreal(k))
		exit(416)
	}
	k = missing(ev[., 4])
	if (k > 0) {
		errprintf("%s event(s) have a missing value\n", strofreal(k))
		exit(416)
	}
	return(ev)
}

/*
	Display various error messages
*/
void error_handle(string scalar r, real scalar code){
	errprintf(r)  
	exit(code)
}

/*
	Match two string vectors
*/
real matrix match_xy(string matrix x, string matrix y){
	real scalar i, j, Mdim
	real matrix M
	string scalar x_i
	
	Mdim = rows(x)
	M = J(Mdim,2,.)
	M[(1::rows(x)),1] = (1::rows(x))

	for (i = 1; i<= rows(x);i++){
		for (j = 1; j<= rows(y);j++){
			if (x[i] == y[j]) {
				M[i,2] = j
			}
		}
	}
	return(M)
}

/* 

Dijkstra's algorithm for finding shortest paths

*/

real matrix Dijkstra_dist(real matrix G, real scalar alpha){
	real scalar n, i
	real matrix dist, Ginv
	
	n = rows(G)
	Ginv = (J(n,n,1):/ G)
	dist = Dijkstra(Ginv,1, alpha)[.,1]
	for (i  = 2; i<= n; i++) {
		dist = (dist, Dijkstra(Ginv,i, alpha)[.,1])
	}
	return(dist')
}


real matrix Dijkstra(real matrix G, real scalar source ,real scalar alpha){
	real matrix Q, dist, prev, alt, u, neighbors
	real scalar k,i,n, nneigh, oneneigh
	

	_editvalue(G,.,0)
	n = rows(G)

	Q = (1::n)
	dist = J(n,1,.)
	prev = J(n,1,.)
	
	dist[source] = 0

	while (rows(Q) > 0){

		u = select(Q,(dist[Q] :== min(dist[Q])))
		u = u[1]
		Q = select(Q, (Q:!=u))
		
		alt = ((G[u,.]):^alpha) :+ dist[u]
		neighbors = select((1::n),(G[u,.] :!= 0)')
		nneigh = rows(neighbors)
		for (i = 1; i<= nneigh; i++) {
			oneneigh = neighbors[i]
			if (alt[oneneigh] < dist[oneneigh]){
				dist[oneneigh] = alt[oneneigh]
				prev[oneneigh] = u
			}
		}
	}
	return(dist, prev)
}

// BROKEN function - Does not give correct results !!!

real matrix Dijkstra_fast(real matrix G, real matrix Glist, real scalar source ,real scalar alpha){
	real matrix Q, dist, prev, alt, u, neighbors
	real scalar k,i,n, nneigh, oneneigh, nlist
	

	//_editvalue(G,.,0)
	n = rows(G)
	nlist = cols(Glist)
	
	Q = (1::n)
	dist = J(n,1,.)
	prev = J(n,1,.)
	
	dist[source] = 0

	while (rows(Q) > 0){

		u = select(Q,(dist[Q] :== min(dist[Q])))
		u = u[1]
		Q = select(Q, (Q:!=u))
		
		alt = ((G[u,.]):^alpha) :+ dist[u]
		alt = ((G[u,.]):^alpha) :+ dist[u]
		nneigh = Glist[u,nlist]
		if (nneigh > 0){
			neighbors =  Glist[u,(1::nneigh)]
		}

		for (i = 1; i<= nneigh; i++) {
			oneneigh = neighbors[i]
			
			if (alt[oneneigh] < dist[oneneigh]){
				dist[oneneigh] = alt[oneneigh]
				prev[oneneigh] = u
			}
		}
	}
	return(dist, prev)
}


real matrix Floyd_Warshall(real matrix G, scalar alpha){
	real matrix dist, z
	real scalar n, i, j, k
	

	_editvalue(G,0,.)
	dist = G
	n = rows(G)
	
	for (i = 1; i<=n; i++){
		if (i != j) {
		for (j= 1 ; j<=n; j++) {
			if (j != k & k != i) {
			for (k = 1; k<=n; k++) {
				if ((dist[i,j] > (dist[i,k] + (dist[k,j]))) | dist[i,j] ==.){
					dist[i,j] = (dist[i,k] + (dist[k,j]))
				}
			}
			}
		}
		}
	}
	return(dist)
}

real matrix Brute_dist(real matrix G){
	real matrix dist, found, prev, prev_old
	real scalar i, n
	
	n = rows(G)
	_editmissing(G,0)
	
	dist = G
	prev = G
	_editvalue(prev,0,.)
	prev_old = prev
	found = G
	i = 2
	
	while ((sum(found) < (n * n-1)) & i < n){
		found = found * G
		found = found :/ found
		_editmissing(found, 0)
		_diag(found, 0)
		dist = dist :+ ((found :!= 0) :* (prev:==.) :* (dist:==0) :* i)
		_diag(dist, J(n,1,0)) 
		i = i + 1
		prev = dist :/ dist
		if (prev == prev_old) {
			i = n
		}
		prev_old = prev
	}
	_editvalue(dist,0,.)
	return(dist)
}

real matrix correlate_nets_rep(real scalar reps, real matrix net1, real matrix net2){
	real matrix temp_net1, results, permutationVec, perm_net1, ifcond
	real scalar nsize, i
	
	temp_net1 = net1
	nsize = rows(temp_net1)
	results = J(reps, 1, 0)
	for (i = 1; i <= reps; i ++) {
		permutationVec = unorder(nsize)
		perm_net1 = temp_net1[permutationVec, permutationVec]
		results[i] = correlate_nets(perm_net1, net2)
	}
	return(results)
}

real scalar correlate_nets(real matrix net1, real matrix net2){
	real scalar r, c
	real matrix Z, temp, corr
	
	Z = J(rows(net1), cols(net1), 1)
	r = rows(net1)
	c = cols(net1)
	
	temp = J(sum(Z:!=0),2, 0)
	temp[.,1] = select(vec(net1), vec(Z))
	temp[.,2] = select(vec(net2), vec(Z))
	corr = correlation(temp)
	return(corr[2,1])
}

/*

Community detection: Newman modularity Q and the Louvain method (Blondel et al. 2008)

*/

real scalar Modularity(real matrix W, real matrix membership, real scalar resolution){
	real matrix k, idx
	real scalar m2, ncomm, q, c

	k = rowsum(W)
	m2 = sum(k)

	if (m2 == 0){
		return(0)
	}

	ncomm = max(membership)
	q = 0
	for (c = 1; c <= ncomm; c++){
		idx = selectindex(membership :== c)
		if (cols(idx) > 0){
			q = q + sum(W[idx, idx]) - resolution * (sum(k[idx,1])^2) / m2
		}
	}
	return(q / m2)
}

/*
	Pops and returns the first element of row vector X, shrinking X in
	place (Mata passes matrix arguments by reference by default - verified
	directly before relying on it here). Used as a FIFO dequeue (Queue, new
	elements appended at the back) and, equivalently, a LIFO pop (Stack,
	new elements prepended at the front) by calculate_betweenness()'s
	Brandes' algorithm - both just need "take the front element". Not
	previously defined anywhere in this file; calculate_betweenness() has
	called it since it was written, so nwbetween.ado has never been able to
	run to completion until this was added.
*/
real scalar dequeue(real matrix X){
	real scalar v

	v = X[1,1]
	if (cols(X) > 1){
		X = X[1,(2::cols(X))]
	}
	else {
		X = J(1,0,.)
	}
	return(v)
}

/*
	Sum of edge weights from node i to all nodes currently assigned to community c
*/
real scalar nw_community_kin(real matrix W, real scalar i, real matrix comm, real scalar c){
	real matrix idx

	idx = selectindex(comm :== c)
	if (cols(idx) == 0){
		return(0)
	}
	return(sum(W[i, idx]))
}

/*
	Remap an arbitrary integer-labeled vector to dense labels 1..k
*/
real matrix nw_community_denserelabel(real matrix v){
	real colvector o, sv, flag
	real matrix out
	real scalar n

	// rank of every value among the distinct values (sort once; the earlier loop searched the whole list of
	// distinct values for every node, quadratic when there are thousands of communities)
	n = rows(v)
	out = J(n, 1, 0)
	if (n == 0) return(out)
	o = order(v[., 1], 1)
	sv = v[o, 1]
	flag = J(n, 1, 1)
	if (n > 1) flag[|2 \ n|] = (sv[|2 \ n|] :!= sv[|1 \ n - 1|])
	out[o] = runningsum(flag)
	return(out)
}

/*
	Louvain community detection (Blondel et al. 2008): greedy local modularity-gain
	moves (phase 1, fixed node visiting order for reproducibility), then aggregate
	communities into a super-node graph and recurse (phase 2), until a full sweep at
	some level produces no further moves.
*/
real matrix Louvain(real matrix W, real scalar resolution){
	real matrix k, comm, Stot, level_comm, W2, M, agg_comm, finalcomm, neighbor_comms, idx
	real matrix nb_w, nb_c
	real scalar n, m2, i, c_old, best_c, best_gain, gain, moved, sweep, k_i, a, c, nc2

	n = rows(W)
	k = rowsum(W)
	m2 = sum(k)

	if (m2 == 0 | n <= 1){
		return((1::n))
	}

	comm = (1::n)
	Stot = k

	moved = 1
	sweep = 0
	while (moved == 1 & sweep < 100){
		moved = 0
		sweep = sweep + 1
		for (i = 1; i <= n; i++){
			c_old = comm[i,1]
			k_i = k[i,1]

			Stot[c_old,1] = Stot[c_old,1] - k_i

			// PERFORMANCE FIX: nw_community_kin(W, i, comm, c) computed the
			// weight from i to community c by scanning ALL n entries of
			// `comm' (selectindex(comm :== c)) and gathering the matching
			// columns of W[i,.] - done once per (i, candidate community)
			// pair, i.e. up to deg(i)+1 times per node per sweep, each an
			// O(n) scan. Since W[i,j]==0 for every j that isn't actually a
			// neighbor of i, that O(n) scan only ever finds, at most,
			// deg(i) nonzero terms among the (up to) n it visits - the
			// same sum is obtained by first restricting to i's own
			// (already-computed, sparse) neighbor list `idx' and grouping
			// THOSE by community, replacing an O(n) scan per candidate
			// community with an O(deg(i)) one. Confirmed as the dominant
			// cost of nwcommunity/detect_communities_louvain() at
			// n=10,000 in a fresh dev/benchmark_suite.do run (63.6s for a
			// sparse random graph with average degree ~10).
			// the node's own loop (present from the second level on, where a super-node holds the weight inside
			// its community) is not a tie to any community: counting it in the weight to the node's own community
			// made every super-node stay where it was, so the aggregation levels never merged anything
			idx = selectindex((W[i,.] :!= 0) :& ((1..n) :!= i))
			if (cols(idx) > 0){
				nb_w = (W[i, idx])'
				nb_c = comm[idx',1]
				neighbor_comms = uniqrows(nb_c)
			}
			else {
				nb_w = J(0,1,.)
				nb_c = J(0,1,0)
				neighbor_comms = J(0,1,0)
			}
			if (sum(neighbor_comms :== c_old) == 0){
				neighbor_comms = neighbor_comms \ c_old
			}

			best_c = c_old
			best_gain = sum(nb_w :* (nb_c :== c_old)) / m2 - resolution * Stot[c_old,1] * k_i / (m2^2)

			for (a = 1; a <= rows(neighbor_comms); a++){
				c = neighbor_comms[a,1]
				gain = sum(nb_w :* (nb_c :== c)) / m2 - resolution * Stot[c,1] * k_i / (m2^2)
				if (gain > best_gain + 1e-12){
					best_gain = gain
					best_c = c
				}
			}

			comm[i,1] = best_c
			Stot[best_c,1] = Stot[best_c,1] + k_i
			if (best_c != c_old){
				moved = 1
			}
		}
	}

	level_comm = nw_community_denserelabel(comm)
	nc2 = max(level_comm)

	if (nc2 == n){
		return(level_comm)
	}

	M = J(n, nc2, 0)
	for (i = 1; i <= n; i++){
		M[i, level_comm[i,1]] = 1
	}
	W2 = M' * W * M

	agg_comm = Louvain(W2, resolution)

	finalcomm = J(n, 1, 0)
	for (i = 1; i <= n; i++){
		finalcomm[i,1] = agg_comm[level_comm[i,1],1]
	}

	return(nw_community_denserelabel(finalcomm))
}

/*
	Label propagation community detection (Raghavan, Albert & Kumar 2007):
	each node starts in its own singleton community; repeatedly, each node
	adopts whichever community its neighbors' total edge weight favors most
	(nw_community_kin(), the same helper Louvain's own greedy search above
	uses) - no modularity optimization at all, just local majority-label
	voting, which is what makes this dramatically cheaper than Louvain for
	very large networks at the cost of less consistent partition quality.

	Both the sweep order AND tie-breaking among equally-favored candidate
	communities are genuinely RANDOMIZED (via unorder() and runiform()),
	matching the textbook algorithm - NOT fixed/deterministic the way
	Louvain's own sweep order above is. This is a deliberate departure
	from this session's usual reproducibility-over-textbook-fidelity
	default, made only after empirically confirming the fixed/
	lowest-index-tiebreak version is not just "less standard" but
	actively WRONG on the simplest possible test case: two triangles
	joined by a single bridge edge collapsed into one giant community
	instead of splitting at the bridge, because a fixed visiting order
	combined with "prefer the lowest-indexed tied community" creates a
	systematic bias - whichever community happens to be checked first in
	a tie keeps absorbing neighbors, cascading into a single dominant
	community. True label propagation's randomization exists specifically
	to prevent this failure mode, not merely to match a textbook - so
	unlike Louvain (whose modularity-GAIN-driven search has no comparable
	directional bias to guard against), reproducibility here is exposed
	via nwcommunity's own seed() option (`set seed` before calling this),
	not attempted via determinism inside the algorithm itself.

	An isolate node (no ties at all) has nothing to vote on and simply
	keeps its own singleton label. Converges when a full sweep makes zero
	moves, capped at 100 sweeps (matching Louvain's own cap) against
	pathological oscillation - label propagation is not proven to always
	converge quickly, unlike Louvain's own modularity-monotonic guarantee.
*/
real matrix LabelPropagation(real matrix W){
	real matrix comm, idx, neighbor_comms, order, weights, winners
	real scalar n, i, ii, c_old, best_w, moved, sweep, a, nwin, pick

	n = rows(W)
	if (n <= 1){
		return((1::n))
	}

	comm = (1::n)
	moved = 1
	sweep = 0
	while (moved == 1 & sweep < 100){
		moved = 0
		sweep = sweep + 1
		order = unorder(n)
		for (ii = 1; ii <= n; ii++){
			i = order[ii]
			idx = selectindex(W[i,.] :!= 0)
			if (cols(idx) == 0){
				continue
			}
			neighbor_comms = uniqrows(comm[idx',1])

			c_old = comm[i,1]
			weights = J(rows(neighbor_comms), 1, .)
			for (a = 1; a <= rows(neighbor_comms); a++){
				weights[a,1] = nw_community_kin(W, i, comm, neighbor_comms[a,1])
			}
			best_w = max(weights)
			winners = select(neighbor_comms, weights :== best_w)
			nwin = rows(winners)
			pick = winners[ceil(runiform(1,1) * nwin), 1]

			comm[i,1] = pick
			if (pick != c_old){
				moved = 1
			}
		}
	}
	return(nw_community_denserelabel(comm))
}

/*
	The same label propagation on the symmetric weighted pairs (i, j, w), i < j, of nwg_symweights() instead of the
	dense matrix: the same sweep orders (unorder() per sweep), the same one runiform() per node with ties, the
	same candidates (the communities of the neighbours, in ascending order) and the same weights (added in
	ascending node order), so the partitions are identical to LabelPropagation() for a given seed.
*/
real matrix LabelPropagationPairs(real scalar n, real matrix pairs)
{
	real matrix comm, info
	real colvector ia, ib, iw, ptr, o, nb, w, cn, so, sw, winners, cs, visit, deg
	real scalar moved, sweep, ii, i, c_old, best_w, nwin, pick, a, m, k
	real matrix wsum

	if (n <= 1) return((1::n))
	m = rows(pairs)
	ia = pairs[., 1] \ pairs[., 2]
	ib = pairs[., 2] \ pairs[., 1]
	iw = pairs[., 3] \ pairs[., 3]
	if (m > 0) {
		o = order((ia, ib), (1, 2))
		ia = ia[o]
		ib = ib[o]
		iw = iw[o]
	}
	ptr = J(n + 2, 1, 1)
	if (m > 0) {
		deg = nw_count_by(ia, n)
		ptr[1] = 1
		for (k = 1; k <= n; k++) ptr[k + 1] = ptr[k] + deg[k]
	}
	comm = (1::n)
	moved = 1
	sweep = 0
	while (moved == 1 & sweep < 100) {
		moved = 0
		sweep = sweep + 1
		visit = unorder(n)
		for (ii = 1; ii <= n; ii++) {
			i = visit[ii]
			if (ptr[i + 1] == ptr[i]) continue
			nb = ib[|ptr[i] \ ptr[i + 1] - 1|]
			w = iw[|ptr[i] \ ptr[i + 1] - 1|]
			cn = comm[nb]
			c_old = comm[i, 1]
			if (rows(cn) == 1) {
				cs = cn
				wsum = w
			}
			else {
				o = order((cn, (1::rows(cn))), (1, 2))
				so = cn[o]
				sw = w[o]
				info = panelsetup(so, 1)
				cs = so[info[., 1]]
				wsum = panelsum(sw, info)
			}
			best_w = max(wsum)
			winners = select(cs, wsum :== best_w)
			nwin = rows(winners)
			pick = winners[ceil(runiform(1, 1) * nwin), 1]
			comm[i, 1] = pick
			if (pick != c_old) moved = 1
		}
	}
	return(nw_community_denserelabel(comm))
}

/*
	CONCOR (CONvergence of iterated CORrelations - Breiger, Boorman & Arabie
	1975): builds each node's tie profile (its outgoing ties stacked on its
	incoming ties, self-tie excluded - this captures directed structure
	naturally, unlike an undirected-only method such as Louvain above), takes
	the pairwise correlation matrix of these profiles (Mata's built-in
	correlation(), which treats each column as a variable and each row as an
	observation - exactly this shape), then repeatedly re-correlates that
	matrix with itself. In well-separated block structure this is a
	contraction mapping that converges to a matrix of exactly +1/-1 entries
	(nodes end up perfectly correlated within a block, perfectly anti-
	correlated across the two halves of the split it induces); real data is
	not always this clean, so convergence is capped at maxiter rather than
	asserted. A zero-variance tie profile - every node has this within a
	recursive sub-split once a block's members only tie to nodes *outside*
	the block, since only within-block ties are considered at that point,
	a normal and expected outcome, not a user-input error - produces a
	missing correlation matrix rather than a division-by-zero crash; the
	caller (ConcorSplitIDs below) checks for this and treats it as "this
	branch cannot be split further," the same as any other degenerate
	split. A genuinely isolated node in the *original, full* network (zero
	ties in every direction, so it has no information to split on at any
	depth) is instead checked once, explicitly, before recursion starts -
	see calculate_concor below.
*/
real matrix ConcorConverge(real matrix net, real scalar maxiter){
	real matrix profile, C, Cnew
	real scalar iter

	profile = net \ net'
	C = correlation(profile)
	if (hasmissing(C)){
		return(C)
	}
	for (iter = 1; iter <= maxiter; iter++){
		Cnew = correlation(C)
		if (hasmissing(Cnew)){
			return(Cnew)
		}
		if (max(abs(Cnew :- C)) < 1e-9){
			return(Cnew)
		}
		C = Cnew
	}
	return(C)
}

/*
	Recursively bisect `nodeidx' (a subset of 1..n, indexing into the original
	network `net') `depth' times using CONCOR, returning a rows(nodeidx) x 2
	matrix of [original node index, block id] pairs. Block ids for a depth-d
	call are drawn from 1..2^d, but a branch that cannot be split further
	(all its members end up on the same side of a bisection - a legitimate,
	documented CONCOR outcome, not an error) simply keeps a single id across
	its whole id range rather than every slot necessarily being used.
*/
real matrix ConcorSplitIDs(real matrix net, real scalar depth, real scalar maxiter, real matrix nodeidx){
	real matrix sub, C, split, idxA, idxB, resA, resB, res
	real scalar n

	n = rows(nodeidx)
	if (depth == 0 | n <= 1){
		res = J(n, 2, .)
		res[.,1] = nodeidx
		res[.,2] = J(n,1,1)
		return(res)
	}

	sub = net[nodeidx, nodeidx]
	C = ConcorConverge(sub, maxiter)

	if (hasmissing(C)){
		res = J(n, 2, .)
		res[.,1] = nodeidx
		res[.,2] = J(n,1,1)
		return(res)
	}

	split = (C[.,1] :> 0)

	idxA = select(nodeidx, split)
	idxB = select(nodeidx, 1 :- split)

	if (rows(idxA) == 0 | rows(idxB) == 0){
		res = J(n, 2, .)
		res[.,1] = nodeidx
		res[.,2] = J(n,1,1)
		return(res)
	}

	resA = ConcorSplitIDs(net, depth-1, maxiter, idxA)
	resB = ConcorSplitIDs(net, depth-1, maxiter, idxB)
	resB[.,2] = resB[.,2] :+ 2^(depth-1)

	res = resA \ resB
	res = sort(res, 1)
	return(res)
}

/*
	Fitness of a discrete core/periphery assignment (Borgatti & Everett 1999):
	the Pearson correlation between the observed network `net' and the ideal
	discrete core-periphery pattern it implies - a tie is "expected" between
	any pair where at least one member is core (core-core and core-periphery
	ties both count as structurally expected; only periphery-periphery pairs
	are expected to be tie-free). Self-comparisons are excluded via `idx'
	(precomputed once by the caller - see CorePeriphery below - since it is
	the same off-diagonal mask on every call within one optimization run,
	not worth recomputing per evaluation).
*/
real scalar nw_cp_fitness(real matrix net, real matrix core, real matrix idx){
	real matrix pattern, avec, pvec
	real scalar n

	n = rows(net)
	pattern = ((core * J(1,n,1)) :+ (J(n,1,1) * core')) :> 0
	avec = vec(net)[idx,1]
	pvec = vec(pattern)[idx,1]
	return(correlation((avec,pvec))[1,2])
}

/*
	Discrete core-periphery detection via local search: start from a degree-
	based seed (above-average-degree nodes as an initial core guess), then
	repeatedly try flipping each node's core/periphery status in turn
	(fixed 1..n order, for reproducibility - the same convention Louvain
	above already established), keeping the flip only if it improves the
	fitness score, until a full sweep produces no further improvement or
	`maxiter' sweeps are reached. This is a greedy local optimum, not a
	guaranteed global one - the discrete core-periphery problem is
	combinatorial (2^n possible partitions), the same character of problem
	Louvain's own greedy local search already accepts for modularity.
*/
real matrix CorePeriphery(real matrix net, real scalar maxiter){
	real matrix mask, idx, core, deg, periph
	real scalar n, sweep, moved, i, m
	real scalar sumA, sumAA, varA, sumP, sumAP, c_old, dirn, nP, wsum
	real scalar sumP1, sumAP1, fit0, fit1, varP0, varP1

	n = rows(net)
	if (max(net) <= 0){
		errprintf("{p 0 2 2}Core-periphery detection requires at least one tie in the network.{p_end}\n")
		exit(error(6556))
	}

	mask = J(n,n,1)
	_diag(mask, 0)
	idx = selectindex(vec(mask))

	deg = rowsum(net) :+ colsum(net)'
	core = (deg :> mean(deg))

	// PERFORMANCE FIX (this unit): the search below is a greedy local
	// search over n(*maxiter) candidate single-node flips, and every
	// candidate used to be scored by calling nw_cp_fitness() TWICE
	// (before and after the flip) - each call an O(n^2) full
	// recomputation of the fitness correlation over the *entire*
	// dyad set. That is O(n^2) work per candidate, O(n) candidates per
	// sweep, so O(n^3) per sweep - the confirmed root cause of 255
	// seconds at n=1,000 (docs/PERFORMANCE_BENCHMARKS.md, harmonisation
	// unit 103). Flipping a single node i's core status only changes
	// the "expected pattern" (core[a]+core[b])>0 at the 2(n-1)
	// off-diagonal dyads touching i - and, since a periphery-periphery
	// dyad is the only kind whose expected value depends on BOTH
	// endpoints being periphery, the set of dyads that actually change
	// value on the flip is exactly the dyads between i and every OTHER
	// periphery node - so the whole correlation's sufficient statistics
	// (sums needed for Pearson's r) can be updated in O(n) instead of
	// recomputed in O(n^2). avec (the observed network) never changes
	// during this search, so sumA/sumAA/varA are computed once, up
	// front, outside the loop entirely.
	m = n * (n-1)
	sumA = sum(net)
	sumAA = sum(net:^2)
	varA = m*sumAA - sumA^2

	// One O(n^2) pass to seed sumP/sumAP for the initial core vector -
	// paid once, not per candidate.
	{
		real matrix pattern0
		pattern0 = ((core * J(1,n,1)) :+ (J(n,1,1) * core')) :> 0
		_diag(pattern0, 0)
		sumP = sum(pattern0)
		sumAP = sum(net :* pattern0)
	}

	sweep = 0
	moved = 1
	while (moved & sweep < maxiter){
		moved = 0
		sweep++
		for (i=1; i<=n; i++){
			// pattern is binary (0/1) throughout, so sum(pattern^2) ==
			// sum(pattern) identically - var(P) reduces to sumP*(m-sumP)
			// (a Bernoulli-sum variance), no separate sumPP needed.
			// BUGFIX (caught during this unit's own cross-validation
			// against the pre-fix algorithm, not introduced by it): a
			// zero-variance dyad pattern (e.g. all-periphery or all-
			// core) makes Mata's correlation() return missing (.), and
			// Mata's missing sorts as GREATER than any real number
			// (confirmed directly: ". > 5" is true) - so the pre-fix
			// nw_cp_fitness()-based search actually treats a degenerate
			// fitness as unconditionally "better" than any real one,
			// greedily falling into (and, once there, permanently
			// stuck in, since nothing can then compare greater than
			// missing) a degenerate all-periphery/all-core state
			// whenever the search happens to reach one - not the
			// intended behavior, presumably, but the actual shipped
			// one. An initial version of this rewrite used a "treat
			// zero variance as fitness 0" fallback instead, which is
			// more sensible in isolation but silently changes which
			// local optimum the search converges to - caught by a
			// deterministic 300-network cross-check against the actual
			// pre-fix algorithm (preserved from git history), not by
			// any theoretical review. Fixed by using an explicit
			// missing value in the same zero-variance case, letting
			// Mata's own `>' operator reproduce the exact same quirk.
			varP0 = sumP*(m-sumP)
			fit0 = (varP0 <= 0 | varA <= 0) ? . : (m*sumAP - sumA*sumP) / sqrt(varA*varP0)

			c_old = core[i,1]
			periph = (core :== 0)
			periph[i,1] = 0
			nP = sum(periph)
			wsum = sum(periph :* (net[i,.]' :+ net[.,i]))
			dirn = (c_old == 1 ? -1 : 1)
			sumP1 = sumP + dirn*2*nP
			sumAP1 = sumAP + dirn*wsum
			varP1 = sumP1*(m-sumP1)
			fit1 = (varP1 <= 0 | varA <= 0) ? . : (m*sumAP1 - sumA*sumP1) / sqrt(varA*varP1)

			if (fit1 > fit0 + 1e-12){
				core[i,1] = 1 - c_old
				sumP = sumP1
				sumAP = sumAP1
				moved = 1
			}
		}
	}

	// Final reported fitness computed via one exact, full O(n^2)
	// recomputation (negligible cost paid once) rather than trusting
	// the incrementally-tracked sumP/sumAP - avoids any concern about
	// accumulated floating-point drift over many incremental updates.
	return(core \ nw_cp_fitness(net, core, idx))
}

/*
	Adjacency lists of the symmetric pairs (i, j, w), i < j, as three arrays: ptr[i]..ptr[i+1]-1 index the neighbours
	nb (ascending) and the weights w of node i.
*/
void nw_pairs_csr(real scalar n, real matrix pairs, real colvector ptr, real colvector nb, real colvector w)
{
	real colvector ia, ib, iw, o, deg
	real scalar k

	ptr = J(n + 2, 1, 1)
	nb = J(0, 1, .)
	w = J(0, 1, .)
	if (rows(pairs) == 0) return
	ia = pairs[., 1] \ pairs[., 2]
	ib = pairs[., 2] \ pairs[., 1]
	iw = pairs[., 3] \ pairs[., 3]
	o = order((ia, ib), (1, 2))
	ia = ia[o]
	nb = ib[o]
	w = iw[o]
	deg = nw_count_by(ia, n)
	for (k = 1; k <= n; k++) ptr[k + 1] = ptr[k] + deg[k]
}

/*
	CorePeriphery() on the symmetric weighted pairs of nwg_symweights() instead of the n x n matrix (the matrix
	version holds six of them): the same search, the same flips; the sums that the matrix version takes over all
	cells come from the pairs, and the reported fitness is Pearson's r from the same sums instead of
	correlation() of two vectors of n(n-1) cells (equal up to rounding in the last digits).
*/
real matrix CorePeripheryPairs(real scalar n, real matrix pairs, real scalar maxiter)
{
	real colvector ptr, nb, w, sw, deg, core, ia, ib, pw
	real scalar m, sumA, sumAA, varA, sumP, sumAP, sweep, moved, i, c_old, nP, wsum, dirn, nPer
	real scalar sumP1, sumAP1, fit0, fit1, varP0, varP1, fit, mx, k

	mx = (rows(pairs) > 0 ? max(pairs[., 3]) : 0)
	if (mx < 0) mx = 0
	if (mx <= 0) {
		errprintf("{p 0 2 2}Core-periphery detection requires at least one tie in the network.{p_end}\n")
		exit(error(6556))
	}
	nw_pairs_csr(n, pairs, ptr, nb, w)
	sw = J(n, 1, 0)
	for (i = 1; i <= n; i++) {
		if (ptr[i + 1] > ptr[i]) sw[i] = sum(w[|ptr[i] \ ptr[i + 1] - 1|])
	}
	deg = sw :+ sw
	core = (deg :> mean(deg))

	m = n * (n - 1)
	sumA = 2 * sum(pairs[., 3])
	sumAA = 2 * sum(pairs[., 3] :^ 2)
	varA = m * sumAA - sumA^2

	nPer = n - sum(core)
	sumP = m - nPer * (nPer - 1)
	ia = pairs[., 1]
	ib = pairs[., 2]
	pw = pairs[., 3]
	sumAP = sumA - 2 * sum(select(pw, (core[ia] :== 0) :& (core[ib] :== 0)))

	sweep = 0
	moved = 1
	while (moved & sweep < maxiter) {
		moved = 0
		sweep++
		for (i = 1; i <= n; i++) {
			varP0 = sumP * (m - sumP)
			fit0 = (varP0 <= 0 | varA <= 0) ? . : (m * sumAP - sumA * sumP) / sqrt(varA * varP0)
			c_old = core[i, 1]
			nP = nPer - (c_old == 0)
			wsum = 0
			if (ptr[i + 1] > ptr[i]) {
				k = ptr[i]
				wsum = sum((core[nb[|k \ ptr[i + 1] - 1|]] :== 0) :* (w[|k \ ptr[i + 1] - 1|] :+ w[|k \ ptr[i + 1] - 1|]))
			}
			dirn = (c_old == 1 ? -1 : 1)
			sumP1 = sumP + dirn * 2 * nP
			sumAP1 = sumAP + dirn * wsum
			varP1 = sumP1 * (m - sumP1)
			fit1 = (varP1 <= 0 | varA <= 0) ? . : (m * sumAP1 - sumA * sumP1) / sqrt(varA * varP1)
			if (fit1 > fit0 + 1e-12) {
				core[i, 1] = 1 - c_old
				nPer = nPer + (c_old == 1 ? 1 : -1)
				sumP = sumP1
				sumAP = sumAP1
				moved = 1
			}
		}
	}
	nPer = n - sum(core)
	sumP = m - nPer * (nPer - 1)
	sumAP = sumA - 2 * sum(select(pw, (core[ia] :== 0) :& (core[ib] :== 0)))
	varP0 = sumP * (m - sumP)
	fit = (varP0 <= 0 | varA <= 0) ? . : (m * sumAP - sumA * sumP) / sqrt(varA * varP0)
	return(core \ fit)
}

/*
	nw_faction_fitness(): the "factions" analog of nw_cp_fitness() above -
	correlation between the observed tie matrix and the IDEAL factions
	pattern (1 if two nodes share the SAME group, 0 otherwise - unlike
	core-periphery's own "at least one endpoint is core" OR pattern, this
	is an equality test between two nodes' own group labels). `groups' is
	an n x 1 column of group labels 1..K; `idx' is the same precomputed
	off-diagonal mask CorePeriphery() itself uses (identical role, kept
	as a separate copy - see this file's own general style of not
	sharing tiny helper bodies across genuinely different algorithms).
*/
real scalar nw_faction_fitness(real matrix net, real matrix groups, real matrix idx){
	real matrix pattern, avec, pvec
	real scalar n

	n = rows(net)
	pattern = (groups * J(1,n,1)) :== (J(n,1,1) * groups')
	avec = vec(net)[idx,1]
	pvec = vec(pattern)[idx,1]
	return(correlation((avec,pvec))[1,2])
}

/*
	Factions (UCINET's own classical technique): partition nodes into a
	SPECIFIED number `K' of groups to maximize the correlation between
	the observed network and the ideal "everyone in the same group is
	tied, everyone in different groups is not" block pattern - the
	assortative-block-model sibling of CorePeriphery() above, same
	general "greedy local search from a real-property seed" shape
	Louvain/CorePeriphery both already use in this file, generalized
	from a fixed 2-group (core/periphery) partition to an
	arbitrary-K-group one.

	Seeded by sorting nodes by degree (descending) and assigning them to
	groups round-robin - spreads high- and low-degree nodes evenly
	across every group as a starting point, rather than an arbitrary
	block split, mirroring CorePeriphery()'s own "seed from a real
	network property, not arbitrarily" precedent. Repeatedly tries
	moving each node (fixed 1..n order, for reproducibility - the same
	convention Louvain/CorePeriphery both already establish) to every
	OTHER group, keeping whichever single move (including "no move")
	most improves the fitness, until a full sweep produces no
	improvement or `maxiter' sweeps are reached.

	Deliberately NOT given CorePeriphery()'s own later O(n) incremental-
	fitness-update optimization (that file's own header comment on why:
	a real, separate performance pass, done only after the 2-group
	version was already correct and shipped) - a real, disclosed v1
	scope choice, not an oversight: each candidate move here recomputes
	the full O(n^2) fitness correlation directly via
	nw_faction_fitness(), exactly like CorePeriphery()'s own original,
	pre-optimization version did. Fine for the moderate network sizes
	typical of SNA datasets; a future pass could re-derive the same
	incremental-sufficient-statistics trick for the K-group equality
	pattern if a large-network use case needs it.
*/
real matrix Factions(real matrix net, real scalar K, real scalar maxiter){
	real matrix mask, idx, groups, deg, byDeg
	real scalar n, sweep, moved, i, g, orig, bestg, bestfit, fit1

	n = rows(net)
	if (max(net) <= 0){
		errprintf("{p 0 2 2}Factions detection requires at least one tie in the network.{p_end}\n")
		exit(error(6556))
	}
	if (K < 2 | K > n){
		errprintf("{p 0 2 2}Factions requires groups() to be between 2 and the number of nodes.{p_end}\n")
		exit(error(6556))
	}

	mask = J(n,n,1)
	_diag(mask, 0)
	idx = selectindex(vec(mask))

	deg = rowsum(net) :+ colsum(net)'
	// ties in degree are broken by node number (sort() on a single key breaks ties at random, using the
	// random-number stream, so the old partitions were not reproducible); canonical order: degree descending, node ascending
	byDeg = sort((( 1::n), deg), (-2,1))		// column 1 = node index, sorted by descending degree (column 2)
	groups = J(n,1,.)
	for (i=1; i<=n; i++) {
		groups[byDeg[i,1],1] = mod(i-1, K) + 1
	}

	sweep = 0
	moved = 1
	while (moved & sweep < maxiter){
		moved = 0
		sweep++
		for (i=1; i<=n; i++){
			orig = groups[i,1]
			bestg = orig
			bestfit = nw_faction_fitness(net, groups, idx)
			for (g=1; g<=K; g++){
				if (g == orig) continue
				groups[i,1] = g
				fit1 = nw_faction_fitness(net, groups, idx)
				groups[i,1] = orig
				if (fit1 > bestfit + 1e-12){
					bestfit = fit1
					bestg = g
				}
			}
			if (bestg != orig){
				groups[i,1] = bestg
				moved = 1
			}
		}
	}

	return(groups \ nw_faction_fitness(net, groups, idx))
}

/*
	Bron-Kerbosch (1973) maximal clique enumeration, without pivoting -
	the classic, textbook recursive algorithm: R is the clique built so
	far, P is the set of candidates that could still extend it (every
	remaining candidate is already known to be tied to every member of
	R, an invariant maintained by intersecting with each chosen node's
	own neighbor set on recursion), X is the set of candidates already
	fully explored (excluded so the same maximal clique is never
	reported twice, once found via a different member as the "last one
	added"). A clique is maximal - reported - exactly when both P and X
	are empty: no candidate remains that could extend it, and none was
	skipped that would have. All three sets are represented as 0/1
	indicator row vectors over 1..n (not lists of node indices) - Mata
	has no lightweight dynamic set type, and elementwise :& intersection
	is both simpler and faster than fiddling with `uniqrows()`-style set
	operations on index lists for this. Deliberately the plain, unpivoted
	version rather than the standard pivoting optimization (which
	restricts the outer loop to a subset of P chosen to minimize
	recursive branching) - correctness here is easier to reason about
	and verify by hand than the pivoted variant, and this package's own
	target network scale (moderate SNA datasets, not internet-scale
	graphs) does not need the asymptotic improvement pivoting buys.
	Worst-case exponential in the number of maximal cliques a graph can
	have (a mathematical property of the *problem*, true of any correct
	algorithm, not a defect of this particular implementation) - a dense
	network could in principle take a very long time; not specially
	guarded against here beyond documenting it (see nwclique.ado's own
	"Supported network types" section).
*/
real matrix BronKerbosch(real matrix adj, real rowvector R, real rowvector P, real rowvector X){
	real matrix results, childresults
	real rowvector Nv, newR, PX, Nu, branch
	real scalar n, v, u, best, cnt

	n = cols(P)
	results = J(0, n, 0)

	if (sum(P) == 0 & sum(X) == 0){
		return(R)
	}

	// PERFORMANCE FIX (this unit): added standard Bron-Kerbosch pivoting
	// (Tomita, Tanaka & Takahashi 2006), replacing the plain unpivoted
	// version this function's own header comment previously defended as
	// sufficient for "this package's own target network scale." That
	// assumption no longer holds now the package targets n=10,000:
	// confirmed directly that the unpivoted version's SEARCH TREE, not
	// its actual output, was the problem - a 10,000-node/avg-degree-10
	// random graph has only ~170 maximal cliques (same order of
	// magnitude as at n=1,000-2,000, confirmed empirically), yet the
	// unpivoted search took 28GB+ of RAM and was killed before
	// completing, while n=2,000 alone already took 13 seconds for the
	// same ~170-clique output - a search-tree blow-up, not a
	// combinatorial-output blow-up like nwkplex's genuinely inherent
	// k>=2 case. Pivoting fixes exactly this: pick any u in P union X
	// maximizing |P intersect N(u)|, then only branch on P \ N(u)
	// instead of all of P - every vertex adjacent to u is guaranteed to
	// be covered by some other branch (through u itself or through one
	// of u's own P-neighbors explored elsewhere), so skipping it here
	// cannot drop any maximal clique. This is a well-established,
	// textbook correctness-preserving optimization - it changes how
	// many redundant branches are explored, never which final maximal
	// cliques are found - verified directly regardless, by cross-
	// checking the exact SET of returned cliques (not just the count)
	// against the pre-fix unpivoted algorithm on many small/medium
	// graphs where the unpivoted version still completes quickly.
	PX = P :| X
	best = -1
	u = 0
	for (v = 1; v <= n; v++){
		if (PX[v] == 0) continue
		cnt = sum(P :& adj[v,.])
		if (cnt > best){
			best = cnt
			u = v
		}
	}
	Nu = adj[u,.]
	branch = P :& (1 :- Nu)

	for (v = 1; v <= n; v++){
		if (branch[v] == 0) continue
		Nv = adj[v,.]
		newR = R
		newR[v] = 1
		childresults = BronKerbosch(adj, newR, P :& Nv, X :& Nv)
		results = results \ childresults
		P[v] = 0
		X[v] = 1
	}
	return(results)
}

/*
	is_valid_kplex(S, k): S is the induced adjacency submatrix (diagonal
	zeroed) of some candidate node set; true iff every member's degree
	within S is at least (size of S) - k, the Seidman & Foster (1978)
	definition of a k-plex (a k=1 plex is exactly a clique - every
	member missing 0 ties - so this generalizes BronKerbosch()'s own
	notion directly). A size-0 or size-1 set is trivially always valid
	(nothing to violate).
*/
real scalar is_valid_kplex(real matrix S, real scalar k){
	real scalar s

	s = rows(S)
	if (s <= 1) return(1)
	return(min(rowsum(S)) :>= (s - k))
}

/*
	KPlex(): maximal k-plex enumeration, structurally the same
	Bron-Kerbosch-style R/P/X backtracking as BronKerbosch() above (see
	its own header comment for the full explanation of the R/P/X
	scheme and why plain 0/1 indicator row vectors are used instead of
	index lists) - the only real difference is HOW a candidate is
	determined to still be addable to the set being built. For a
	clique, a candidate must be adjacent to every existing member,
	checked by a cheap neighbor-row intersection; a k-plex candidate
	only needs each member's own missing-tie budget (k-1) to still be
	respected once the candidate joins, which depends on the exact
	membership, not just simple adjacency - so `newR` is a genuine
	*superset* check on the whole induced (m+1)-node submatrix, via
	is_valid_kplex(), for every remaining candidate, at every level.
	This is asymptotically more expensive than BronKerbosch()'s own
	set-intersection update but unambiguously correct, matching this
	session's own established preference (see BronKerbosch()'s own
	comment) for hand-verifiable correctness over asymptotic elegance
	at this package's target (moderate) network scale.

	Correctness of reusing the same R/P/X maximality-tracking scheme
	for k-plexes (not just cliques) rests on k-plexes being downward
	*hereditary*: for any valid k-plex S and any subset S' of S, S' is
	itself a valid k-plex under the same k. Proof sketch: for r in S',
	degree_r(S') >= degree_r(S) - |S \ S'| (removing nodes can remove at
	most that many of r's neighbors) >= (|S| - k) - |S \ S'| = |S'| - k,
	using the given bound degree_r(S) >= |S| - k. This is exactly the
	property BronKerbosch()'s own P/X bookkeeping relies on (a node
	ruled out at one point in the search can never legitimately become
	part of a still-unexplored maximal set built from a superset of the
	current R), so the same non-redundant enumeration argument applies.
*/
real matrix KPlex(real matrix adj, real scalar k, real rowvector R, real rowvector P, real rowvector X){
	real matrix results, childresults, S
	real rowvector Pcopy, newR, newP, newX, Ridx, idx
	real scalar n, v, u

	n = cols(P)
	results = J(0, n, 0)

	if (sum(P) == 0 & sum(X) == 0){
		return(R)
	}

	Pcopy = P
	for (v = 1; v <= n; v++){
		if (Pcopy[v] == 0) continue

		newR = R
		newR[v] = 1
		Ridx = selectindex(newR)

		newP = J(1, n, 0)
		for (u = 1; u <= n; u++){
			if (u == v | P[u] == 0) continue
			idx = (Ridx, u)
			S = adj[idx, idx]
			if (is_valid_kplex(S, k)) newP[u] = 1
		}

		newX = J(1, n, 0)
		for (u = 1; u <= n; u++){
			if (X[u] == 0) continue
			idx = (Ridx, u)
			S = adj[idx, idx]
			if (is_valid_kplex(S, k)) newX[u] = 1
		}

		childresults = KPlex(adj, k, newR, newP, newX)
		results = results \ childresults
		P[v] = 0
		X[v] = 1
	}
	return(results)
}

/*
	bfs_augment(cap, flow, s, t, parent): a single Edmonds-Karp BFS
	augmenting-step over an explicit N x N capacity/flow matrix pair
	(the standard, textbook max-flow algorithm - BFS repeatedly finds
	the shortest remaining-capacity path from s to t, augments along
	it, until none remains). Returns 1 and fills `parent' with the
	predecessor chain (parent[v] = the node BFS reached v from) if a
	path with positive residual capacity (cap[u,v] - flow[u,v] > 0)
	exists from s to t; returns 0 (parent left as J(1,N,0)) once none
	does, at which point the accumulated flow equals the max flow
	(the standard max-flow/min-cut theorem). Used by
	maxflow_vertex_split() below on a "vertex-split" capacity graph,
	not a plain edge-capacity graph - see that function's own header
	comment for what the capacities themselves represent.
*/
real scalar bfs_augment(real matrix cap, real matrix flow, real scalar s, real scalar t, real rowvector parent){
	real scalar N, u, v, qhead, qtail, k, nc
	real rowvector visited, queue, residual, candidates

	N = rows(cap)
	visited = J(1,N,0)
	parent = J(1,N,0)
	queue = J(1,N,0)
	qhead = 1
	qtail = 1
	queue[1] = s
	visited[s] = 1

	// BUGFIX: used to scan every one of the N columns one at a time
	// via an interpreted for(v=1..N) loop for EACH dequeued node - a
	// dense O(N) row scan regardless of how sparse the residual graph
	// actually is, and BFS can dequeue up to N nodes, so O(N^2) per
	// call. Replaced with a single vectorized row-extraction +
	// selectindex() per dequeued node - same result (which candidates
	// qualify doesn't change), computed as one fast vectorized
	// operation instead of N interpreted ones. The early-return-the-
	// instant-t-is-found optimization the old per-cell loop had is
	// replaced by an equivalent check once per dequeued node instead
	// of once per candidate edge - still correct (some already-queued
	// nodes may go unprocessed once t is found, exactly as before;
	// which shortest augmenting path Edmonds-Karp happens to use
	// doesn't affect max-flow correctness, only which path is picked
	// when several of the same shortest length exist).
	while (qhead <= qtail) {
		u = queue[qhead]
		qhead++
		residual = cap[u,.] - flow[u,.]
		candidates = selectindex((residual :> 0) :& (visited :== 0))
		nc = cols(candidates)
		for (k=1; k<=nc; k++) {
			v = candidates[k]
			visited[v] = 1
			parent[v] = u
			qtail++
			queue[qtail] = v
		}
		if (visited[t] == 1) return(1)
	}
	return(0)
}

/*
	Sparse vertex-split max-flow infrastructure (harmonisation unit
	108, docs/CERTIFICATION.md; user directive: "optimize... for 10k
	nodes... feel free to use C plugins or other libraries if needed").
	build_vertexsplit_basecap()/maxflow_vertex_split_shared() above
	already cut fast_min_cut_search()'s CALL COUNT from O(n^2) to
	O(delta^2) (unit 102), but each of those O(delta^2) calls still
	does O(n^2) work internally against a dense (2n)x(2n) matrix -
	confirmed as the remaining reason nwkcomponents/nwcohesion still
	do not complete at n=10,000 (28GB+/9.5GB+ RAM observed directly,
	killed before finishing). This block represents the SAME vertex-
	split graph as an explicit directed edge list instead - the
	standard adjacency-list max-flow representation (parallel arrays
	edgeTo/edgeCap, each edge's own reverse-edge index in edgeRev, and
	a linked-list-style adjacency via headEdge[v]/nextEdge[e] - Mata
	has no native array-of-lists type, so this is the usual
	competitive-programming workaround) - built ONCE per
	fast_min_cut_search()/min_vertex_cutset() call (an unavoidable
	O(n^2) scan of the dense `adj' input itself, done via a single
	vectorized selectindex() over the flattened matrix rather than an
	interpreted double loop, so it is memory-bound, not interpreter-
	loop-bound) and shared across all of that call's own O(delta^2)
	queries via pointers - only the flow array (not the topology) is
	reset between queries, and only the current query's own s/t
	internal-edge capacities are temporarily bumped to `bignum' and
	restored after, mirroring maxflow_vertex_split_shared()'s own
	"mutate 2 cells, restore" discipline exactly. Each individual
	max-flow query then costs O(kappa*(n+m)) instead of O(n^2) (kappa,
	the flow value actually found, is bounded by the minimum degree
	delta for every query fast_min_cut_search() makes - see its own
	header comment - so this is a genuine asymptotic win for sparse
	graphs, not just a constant-factor one).

	Node numbering matches build_vertexsplit_basecap() exactly: 1..n
	are "in" nodes, n+1..2n are "out" nodes. Internal edges (v_in ->
	v_out) are built first, in node order, so internal edge v's own
	forward-arc index is always exactly 2*v-1 (its reverse arc index
	2*v) - used by maxflow_sparse_query() to find and patch the
	current query's own s/t capacities directly, without a search.
*/
void build_vertexsplit_sparse(real matrix adj, real scalar bignum,
		pointer(real colvector) scalar edgeToP,
		pointer(real colvector) scalar edgeCapP,
		pointer(real colvector) scalar edgeRevP,
		pointer(real colvector) scalar headEdgeP,
		pointer(real colvector) scalar nextEdgeP){
	real scalar n, N, m, e, u
	real matrix tempadj
	real colvector nzidx, urow, vcol
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge

	n = rows(adj)
	N = 2 * n
	tempadj = adj
	_diag(tempadj, 0)

	// Vectorized structural-edge extraction: vec() flattens column-
	// major, so a nonzero at flattened index i corresponds to row
	// r=mod(i-1,n)+1, col c=floor((i-1)/n)+1 - i.e. edge (u=r, w=c).
	nzidx = selectindex(vec(tempadj) :!= 0)
	m = rows(nzidx)
	if (m > 0) {
		urow = mod(nzidx :- 1, n) :+ 1
		vcol = floor((nzidx :- 1) :/ n) :+ 1
	}
	else {
		urow = J(0,1,0)
		vcol = J(0,1,0)
	}

	edgeTo = J(2*(n+m), 1, 0)
	edgeCap = J(2*(n+m), 1, 0)
	edgeRev = J(2*(n+m), 1, 0)
	headEdge = J(N, 1, 0)
	nextEdge = J(2*(n+m), 1, 0)

	e = 0
	for (u=1; u<=n; u++) {
		e++
		edgeTo[e] = n+u
		edgeCap[e] = 1
		edgeRev[e] = e+1
		nextEdge[e] = headEdge[u]
		headEdge[u] = e

		e++
		edgeTo[e] = u
		edgeCap[e] = 0
		edgeRev[e] = e-1
		nextEdge[e] = headEdge[n+u]
		headEdge[n+u] = e
	}

	for (u=1; u<=m; u++) {
		e++
		edgeTo[e] = vcol[u]
		edgeCap[e] = bignum
		edgeRev[e] = e+1
		nextEdge[e] = headEdge[n+urow[u]]
		headEdge[n+urow[u]] = e

		e++
		edgeTo[e] = n+urow[u]
		edgeCap[e] = 0
		edgeRev[e] = e-1
		nextEdge[e] = headEdge[vcol[u]]
		headEdge[vcol[u]] = e
	}

	(*edgeToP) = edgeTo
	(*edgeCapP) = edgeCap
	(*edgeRevP) = edgeRev
	(*headEdgeP) = headEdge
	(*nextEdgeP) = nextEdge
}

/*
	bfs_augment_sparse: the same Edmonds-Karp BFS augmenting step as
	bfs_augment() above, but walking the edge-list/linked-adjacency
	representation build_vertexsplit_sparse() builds instead of a
	dense capacity matrix - so a node's neighbors are enumerated by
	following its own headEdge/nextEdge chain (degree-proportional
	work) rather than scanning an entire length-N row. `parentEdgeP'
	receives, per visited node, the EDGE INDEX BFS reached it through
	(not the predecessor node directly - the edge index is what
	maxflow_sparse_query() needs to read residual capacity and, via
	edgeRev, find the reverse edge to augment).
*/
real scalar bfs_augment_sparse(real colvector edgeTo, real colvector edgeCap, real colvector flow,
		real colvector headEdge, real colvector nextEdge,
		real scalar N, real scalar s, real scalar t,
		pointer(real colvector) scalar parentEdgeP){
	real colvector visited, queue, parentEdge
	real scalar qhead, qtail, u, e, v

	visited = J(N,1,0)
	queue = J(N,1,0)
	parentEdge = J(N,1,0)
	qhead = 1
	qtail = 1
	queue[1] = s
	visited[s] = 1

	while (qhead <= qtail) {
		u = queue[qhead]
		qhead++
		e = headEdge[u]
		while (e != 0) {
			if ((edgeCap[e] - flow[e]) > 0) {
				v = edgeTo[e]
				if (visited[v] == 0) {
					visited[v] = 1
					parentEdge[v] = e
					if (v == t) {
						(*parentEdgeP) = parentEdge
						return(1)
					}
					qtail++
					queue[qtail] = v
				}
			}
			e = nextEdge[e]
		}
	}
	(*parentEdgeP) = parentEdge
	return(0)
}

/*
	maxflow_sparse_query: the sparse-edge-list analogue of
	maxflow_vertex_split_shared() - identical contract (shared base
	topology via pointers, patches exactly the current query's own s/t
	internal-edge capacities to `bignum' and restores them to 1
	afterward, resets only the flow array between queries), computing
	the same vertex-split max-flow value via the same Edmonds-Karp
	augmenting-path loop, just walking edge lists instead of matrix
	rows/columns.
*/
real scalar maxflow_sparse_query(pointer(real colvector) scalar edgeToP,
		pointer(real colvector) scalar edgeCapP,
		pointer(real colvector) scalar edgeRevP,
		pointer(real colvector) scalar headEdgeP,
		pointer(real colvector) scalar nextEdgeP,
		real scalar n, real scalar bignum, real scalar s, real scalar t){
	real scalar N, maxf, pathflow, pf, v, e, erev
	real colvector flow, parentEdge

	N = 2*n
	(*edgeCapP)[2*s-1] = bignum
	(*edgeCapP)[2*t-1] = bignum

	flow = J(rows(*edgeToP), 1, 0)
	maxf = 0
	while (bfs_augment_sparse(*edgeToP, *edgeCapP, flow, *headEdgeP, *nextEdgeP, N, n+s, t, &parentEdge)) {
		pathflow = bignum
		v = t
		while (v != n+s) {
			e = parentEdge[v]
			pf = (*edgeCapP)[e] - flow[e]
			if (pf < pathflow) pathflow = pf
			v = (*edgeToP)[(*edgeRevP)[e]]
		}
		v = t
		while (v != n+s) {
			e = parentEdge[v]
			erev = (*edgeRevP)[e]
			flow[e] = flow[e] + pathflow
			flow[erev] = flow[erev] - pathflow
			v = (*edgeToP)[erev]
		}
		maxf = maxf + pathflow
	}

	(*edgeCapP)[2*s-1] = 1
	(*edgeCapP)[2*t-1] = 1
	return(maxf)
}

/*
	bfs_augment_sparse_buffered: identical BFS logic to bfs_augment_sparse()
	above, but `visited'/`queue'/`parentEdge' are CALLER-OWNED buffers
	(passed by pointer, sized once for the whole query sequence) instead
	of freshly J()-allocated on every single call - see
	maxflow_sparse_query_buffered()'s own header comment for why this
	matters. `visited' uses a monotonically-increasing `stamp' instead of
	a literal 0/1 reset: an entry is "visited (by this call)" exactly
	when it equals the CURRENT stamp, so a fresh traversal needs no O(N)
	zeroing pass - the caller just increments the stamp before each call.
	`queue' needs no reset at all even without the stamp trick: `qhead'/
	`qtail' always start at 1 and only ever advance to positions this
	SAME call has itself written, so no stale entry from an earlier call
	is ever read. `parentEdge' has the identical property (only read at
	indices this call marked visited).
*/
real scalar bfs_augment_sparse_buffered(real colvector edgeTo, real colvector edgeCap, real colvector flow,
		real colvector headEdge, real colvector nextEdge,
		real scalar s, real scalar t,
		pointer(real colvector) scalar visitedP,
		pointer(real colvector) scalar queueP,
		pointer(real colvector) scalar parentEdgeP,
		real scalar stamp){
	real scalar qhead, qtail, u, e, v

	qhead = 1
	qtail = 1
	(*queueP)[1] = s
	(*visitedP)[s] = stamp

	while (qhead <= qtail) {
		u = (*queueP)[qhead]
		qhead++
		e = headEdge[u]
		while (e != 0) {
			if ((edgeCap[e] - flow[e]) > 0) {
				v = edgeTo[e]
				if ((*visitedP)[v] != stamp) {
					(*visitedP)[v] = stamp
					(*parentEdgeP)[v] = e
					if (v == t) return(1)
					qtail++
					(*queueP)[qtail] = v
				}
			}
			e = nextEdge[e]
		}
	}
	return(0)
}

/*
	maxflow_sparse_query_buffered: identical contract and result to
	maxflow_sparse_query() above, for the callers that run it inside a
	tight O(n) (fast_min_cut_search_edges()) or O(delta^2)
	(fast_min_cut_search()) loop of independent queries against the SAME
	shared topology. Those callers now allocate `visited'/`queue'/
	`parentEdge' (each sized N=2n) and a `stamp' counter exactly ONCE for
	their entire query sequence and pass them through here by pointer,
	instead of this function (or bfs_augment_sparse() inside it)
	re-allocating fresh O(N) buffers on every one of the potentially
	thousands of augmenting-path BFS calls a single such sequence makes -
	the buffer-reuse follow-on flagged in docs/CERTIFICATION.md/
	docs/ROADMAP.md after the max-flow query-sharing fix (harmonisation
	unit 108) as the likely dominant remaining allocation cost for the
	"confirm this subgraph already meets the target k" case specifically
	(disproving a lower bound can early-exit on the first small cut
	found; proving one cannot, and so pays this cost on every query).
	`flow' itself still gets a fresh J() per query (unlike
	visited/queue/parentEdge, its own VALUES - not just "touched or not"
	- are read arithmetically and must genuinely start at zero for each
	new query's own residual graph) - out of scope for this fix, and a
	strictly smaller, already-necessary O(edges) cost per query either
	way.
*/
real scalar maxflow_sparse_query_buffered(pointer(real colvector) scalar edgeToP,
		pointer(real colvector) scalar edgeCapP,
		pointer(real colvector) scalar edgeRevP,
		pointer(real colvector) scalar headEdgeP,
		pointer(real colvector) scalar nextEdgeP,
		real scalar n, real scalar bignum, real scalar s, real scalar t,
		pointer(real colvector) scalar visitedP,
		pointer(real colvector) scalar queueP,
		pointer(real colvector) scalar parentEdgeP,
		pointer(real scalar) scalar stampP){
	real scalar maxf, pathflow, pf, v, e, erev
	real colvector flow

	(*edgeCapP)[2*s-1] = bignum
	(*edgeCapP)[2*t-1] = bignum

	flow = J(rows(*edgeToP), 1, 0)
	maxf = 0
	(*stampP) = (*stampP) + 1
	while (bfs_augment_sparse_buffered(*edgeToP, *edgeCapP, flow, *headEdgeP, *nextEdgeP, n+s, t, visitedP, queueP, parentEdgeP, *stampP)) {
		pathflow = bignum
		v = t
		while (v != n+s) {
			e = (*parentEdgeP)[v]
			pf = (*edgeCapP)[e] - flow[e]
			if (pf < pathflow) pathflow = pf
			v = (*edgeToP)[(*edgeRevP)[e]]
		}
		v = t
		while (v != n+s) {
			e = (*parentEdgeP)[v]
			erev = (*edgeRevP)[e]
			flow[e] = flow[e] + pathflow
			flow[erev] = flow[erev] - pathflow
			v = (*edgeToP)[erev]
		}
		maxf = maxf + pathflow
		(*stampP) = (*stampP) + 1
	}

	(*edgeCapP)[2*s-1] = 1
	(*edgeCapP)[2*t-1] = 1
	return(maxf)
}

/*
	build_vertexsplit_sparse_edges: identical construction to
	build_vertexsplit_sparse() above, but taking an already-sparse
	symmetric edge list (eu, ev - each undirected tie listed once in
	each direction, the same convention edgelist() uses elsewhere in
	this file) directly, instead of scanning a dense adjacency matrix
	to discover one. Exists so KComponentsEdges() below (its own header
	comment explains why) never has to touch a dense n-by-n matrix at
	all, at any recursion level - not even the single vectorized
	vec()/selectindex() scan build_vertexsplit_sparse() still needs.
*/
void build_vertexsplit_sparse_edges(real scalar n, real colvector eu, real colvector ev, real scalar bignum,
		pointer(real colvector) scalar edgeToP,
		pointer(real colvector) scalar edgeCapP,
		pointer(real colvector) scalar edgeRevP,
		pointer(real colvector) scalar headEdgeP,
		pointer(real colvector) scalar nextEdgeP){
	real scalar N, m, e, u
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge

	N = 2 * n
	m = rows(eu)

	edgeTo = J(2*(n+m), 1, 0)
	edgeCap = J(2*(n+m), 1, 0)
	edgeRev = J(2*(n+m), 1, 0)
	headEdge = J(N, 1, 0)
	nextEdge = J(2*(n+m), 1, 0)

	e = 0
	for (u=1; u<=n; u++) {
		e++
		edgeTo[e] = n+u
		edgeCap[e] = 1
		edgeRev[e] = e+1
		nextEdge[e] = headEdge[u]
		headEdge[u] = e

		e++
		edgeTo[e] = u
		edgeCap[e] = 0
		edgeRev[e] = e-1
		nextEdge[e] = headEdge[n+u]
		headEdge[n+u] = e
	}

	for (u=1; u<=m; u++) {
		e++
		edgeTo[e] = ev[u]
		edgeCap[e] = bignum
		edgeRev[e] = e+1
		nextEdge[e] = headEdge[n+eu[u]]
		headEdge[n+eu[u]] = e

		e++
		edgeTo[e] = n+eu[u]
		edgeCap[e] = 0
		edgeRev[e] = e-1
		nextEdge[e] = headEdge[ev[u]]
		headEdge[ev[u]] = e
	}

	(*edgeToP) = edgeTo
	(*edgeCapP) = edgeCap
	(*edgeRevP) = edgeRev
	(*headEdgeP) = headEdge
	(*nextEdgeP) = nextEdge
}

/*
	fast_min_cut_search_edges: the edge-list-native equivalent of
	fast_min_cut_search() above - identical Esfahanian & Hakimi (1984)
	driver logic (see that function's own header comment for the full
	algorithm explanation), but adjacency checks ("is v0 tied to i?",
	"are two of v0's own neighbors tied to each other?") go through a
	CSR (rowptr/colidx) built once from the edge list, or a boolean
	marker array over v0's own neighbor set, instead of dense matrix
	cell lookups - so this function never touches an n-by-n structure
	anywhere, at any point. Exists for KComponentsEdges() below: a
	subgraph whose vertex connectivity is being checked at recursion
	depth d only needs O(edges in that subgraph) work here, not
	O(n_d^2), which matters because a graph needing many sequential
	small cuts before its "remaining" portion stabilizes pays this
	function's own cost once per cut - confirmed directly (see
	KComponentsEdges()'s own header comment) that this repeated
	near-full-size O(n^2) cost, not the max-flow work itself, was the
	dominant remaining reason a benchmark network took 79.9 seconds at
	n=5,000 even after this same unit's sparse max-flow fix.
*/
real rowvector fast_min_cut_search_edges(real scalar n, real colvector eu, real colvector ev, | real scalar target){
	real scalar m, i, j, v0, delta, f, minflow, best_s, best_t, bignum, e, has_target, stamp
	real colvector deg, rowptr, colidx, cursor
	real rowvector neighbors_v0, isNbrJ
	pointer(real colvector) scalar edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge
	real colvector visited, queue, parentEdge

	// BUGFIX (this unit): step (2) below - "v0 to every vertex it is
	// NOT adjacent to" - is genuinely O(n-1-delta) queries, not O(delta)
	// as this function's own header comment (inherited unmodified from
	// harmonisation unit 102) claims. That claim was never actually
	// wrong for the *specific* benchmark graphs unit 102 tested (delta
	// happened to be close to n there), but is wrong in general: a
	// vertex of degree 1 has essentially n-2 non-neighbors, all of
	// which get queried. Confirmed as the real remaining bottleneck
	// behind KComponentsEdges() taking 70+ seconds per recursion level
	// on a benchmark network with a near-isolated minimum-degree node -
	// direct per-call instrumentation showed ~5,000 max-flow queries in
	// a single fast_min_cut_search_edges() call, not the expected O(1)
	// handful. KComponentsEdges() (its only caller that matters for
	// this fix) only ever needs to know whether connectivity is below
	// its OWN fixed target k - not the exact global minimum - and only
	// needs SOME (s,t) pair achieving a cut below k, not the smallest
	// one. `target', when supplied, lets the search stop the instant
	// any query returns a flow strictly less than it: correctness for
	// KComponentsEdges()'s own purposes is unaffected (any cut < k
	// proves conn < k and gives it a valid cutset to remove), while
	// vertex_connectivity()/every other existing caller keeps getting
	// the exact global minimum by simply not passing `target' at all.
	has_target = (args() == 4)
	m = rows(eu)
	deg = J(n,1,0)
	for (e=1; e<=m; e++) deg[eu[e]] = deg[eu[e]] + 1

	delta = min(deg)
	v0 = 1
	for (i=1; i<=n; i++) {
		if (deg[i] == delta) {
			v0 = i
			i = n + 1
		}
	}

	minflow = delta
	best_s = 0
	best_t = 0

	// CSR of the local subgraph, built once, O(n+m) - used only for
	// adjacency checks below, never for the max-flow itself (that
	// still goes through the edge-list vertex-split representation,
	// same as fast_min_cut_search()).
	rowptr = J(n+1,1,0)
	for (i=1; i<=n; i++) rowptr[i+1] = rowptr[i] + deg[i]
	cursor = rowptr[1::n]
	colidx = J(m,1,0)
	for (e=1; e<=m; e++) {
		colidx[cursor[eu[e]]+1] = ev[e]
		cursor[eu[e]] = cursor[eu[e]] + 1
	}

	bignum = n + 10
	edgeToP = &edgeTo
	edgeCapP = &edgeCap
	edgeRevP = &edgeRev
	headEdgeP = &headEdge
	nextEdgeP = &nextEdge
	build_vertexsplit_sparse_edges(n, eu, ev, bignum, edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP)

	// PERFORMANCE FIX (buffer reuse, flagged in docs/CERTIFICATION.md
	// after this same unit's own query-sharing fix above): visited/
	// queue/parentEdge, sized N=2n, allocated ONCE for this function's
	// entire query sequence (up to O(n) queries below) and reused via
	// maxflow_sparse_query_buffered()'s own stamp trick, instead of
	// bfs_augment_sparse() re-allocating all three fresh on every single
	// augmenting-path BFS call - see that function's own header comment.
	visited = J(2*n,1,0)
	queue = J(2*n,1,0)
	parentEdge = J(2*n,1,0)
	stamp = 0

	// v0's own neighbor set and a marker array for O(1) "is i tied to
	// v0?" checks. BUGFIX: Mata's a::b range operator produces a
	// DESCENDING sequence when a>b (confirmed directly: "6::5" is
	// (6,5), not empty) rather than an empty range - v0 is the
	// MINIMUM-degree vertex, so deg[v0] can genuinely be 0 (an
	// isolated node), making rowptr[v0]+1 > rowptr[v0+1] and silently
	// pulling two bogus colidx entries into neighbors_v0 instead of
	// correctly finding none, without this guard.
	if (rowptr[v0]+1 <= rowptr[v0+1]) neighbors_v0 = colidx[|rowptr[v0]+1,1 \ rowptr[v0+1],1|]'
	else neighbors_v0 = J(1,0,0)
	isNbrJ = J(1, n, 0)
	if (cols(neighbors_v0) > 0) isNbrJ[neighbors_v0] = J(1, cols(neighbors_v0), 1)

	// (2) v0 to every vertex it is NOT adjacent to. Early-exit (see
	// this function's own header comment): once minflow is already
	// strictly below `target', nothing this search could still find
	// matters to KComponentsEdges() - it already knows conn < k and
	// already has a valid (s,t) cutting pair.
	for (i=1; i<=n & !(has_target & minflow < target); i++) {
		if (i != v0 & isNbrJ[i] == 0) {
			f = maxflow_sparse_query_buffered(edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP, n, bignum, v0, i, &visited, &queue, &parentEdge, &stamp)
			if (f < minflow) {
				minflow = f
				best_s = v0
				best_t = i
			}
		}
	}

	// (3) every non-adjacent pair among v0's own neighbors - a fresh
	// marker array per neighbor_i (sized n but only ever populated
	// with that node's own degree-many entries, so the O(n) J()
	// allocation is the only per-i cost beyond the O(degree) fill).
	for (i=1; i<=cols(neighbors_v0) & !(has_target & minflow < target); i++) {
		isNbrJ = J(1, n, 0)
		isNbrJ[colidx[|rowptr[neighbors_v0[i]]+1,1 \ rowptr[neighbors_v0[i]+1],1|]'] = J(1, deg[neighbors_v0[i]], 1)
		for (j=i+1; j<=cols(neighbors_v0) & !(has_target & minflow < target); j++) {
			if (isNbrJ[neighbors_v0[j]] == 0) {
				f = maxflow_sparse_query_buffered(edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP, n, bignum, neighbors_v0[i], neighbors_v0[j], &visited, &queue, &parentEdge, &stamp)
				if (f < minflow) {
					minflow = f
					best_s = neighbors_v0[i]
					best_t = neighbors_v0[j]
				}
			}
		}
	}

	return((minflow, best_s, best_t))
}

/*
	min_vertex_cutset_edges_given: the edge-list-native equivalent of
	min_vertex_cutset_given() above - same construction (re-run max-flow
	on the winning pair, keeping its final flow state; BFS the residual
	graph from s_out; a node whose v_in is reachable but v_out is not is
	a cutset member), just sourced from an edge list instead of a dense
	matrix, and using a CSR for the "plain degree bound, no max-flow
	needed" branch's own neighbor-set lookup.
*/
real rowvector min_vertex_cutset_edges_given(real scalar n, real colvector eu, real colvector ev, real rowvector search){
	real scalar N, bignum, v, i, minflow, best_s, best_t, v0, delta, e, m
	real rowvector cutset, degrees
	real colvector visited, queue, cutset_col, deg, rowptr, colidx, cursor
	real scalar qhead, qtail
	pointer(real colvector) scalar edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge
	real colvector flow, parentEdge
	real scalar pathflow, pf, erev

	minflow = search[1]
	best_s = search[2]
	best_t = search[3]

	if (best_s == 0) {
		if (minflow == 0) return(J(1,0,0))
		m = rows(eu)
		degrees = J(1, n, 0)
		for (e=1; e<=m; e++) degrees[eu[e]] = degrees[eu[e]] + 1
		delta = min(degrees)
		v0 = 1
		for (i=1; i<=n; i++) {
			if (degrees[i] == delta) {
				v0 = i
				i = n + 1
			}
		}
		return(select(ev', eu' :== v0))
	}

	N = 2*n
	bignum = n + 10
	edgeToP = &edgeTo
	edgeCapP = &edgeCap
	edgeRevP = &edgeRev
	headEdgeP = &headEdge
	nextEdgeP = &nextEdge
	build_vertexsplit_sparse_edges(n, eu, ev, bignum, edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP)
	edgeCap[2*best_s-1] = bignum
	edgeCap[2*best_t-1] = bignum

	flow = J(rows(edgeTo), 1, 0)
	while (bfs_augment_sparse(edgeTo, edgeCap, flow, headEdge, nextEdge, N, n+best_s, best_t, &parentEdge)) {
		pathflow = bignum
		v = best_t
		while (v != n+best_s) {
			e = parentEdge[v]
			pf = edgeCap[e] - flow[e]
			if (pf < pathflow) pathflow = pf
			v = edgeTo[edgeRev[e]]
		}
		v = best_t
		while (v != n+best_s) {
			e = parentEdge[v]
			erev = edgeRev[e]
			flow[e] = flow[e] + pathflow
			flow[erev] = flow[erev] - pathflow
			v = edgeTo[erev]
		}
	}

	visited = J(N,1,0)
	queue = J(N,1,0)
	qhead = 1
	qtail = 1
	queue[1] = n+best_s
	visited[n+best_s] = 1
	while (qhead <= qtail) {
		v = queue[qhead]
		qhead++
		e = headEdge[v]
		while (e != 0) {
			if ((edgeCap[e]-flow[e])>0 & visited[edgeTo[e]]==0) {
				visited[edgeTo[e]] = 1
				qtail++
				queue[qtail] = edgeTo[e]
			}
			e = nextEdge[e]
		}
	}

	cutset_col = J(0,1,0)
	for (i=1; i<=n; i++) {
		if (i==best_s | i==best_t) continue
		if (visited[i]==1 & visited[n+i]==0) cutset_col = (cutset_col \ i)
	}
	return(cutset_col')
}

/*
	maxflow_vertex_split(adj, s, t): the *vertex* (node) version of
	max-flow/min-cut, via the standard node-splitting reduction to
	ordinary edge-capacity max-flow (Even 1979): every node v becomes
	two nodes in the flow graph, v_in (index v) and v_out (index n+v),
	joined by a capacity-1 edge - so routing flow through v at all
	"costs" exactly 1 unit of a vertex cut, regardless of how many of
	v's own ties get used - and every original tie (u,w) becomes two
	effectively-uncapped edges u_out->w_in and w_out->u_in (undirected,
	traversable either way; a large-but-finite capacity is used instead
	of a true infinity since Mata has no such value and the true
	maximum possible flow can never exceed n anyway). s and t
	themselves get an uncapped v_in->v_out edge too, since a vertex cut
	separating them is only meaningful for the nodes *between* them,
	never s or t themselves. Requires s and t to not be directly tied
	(adj[s,t]==0) - Menger's theorem's own vertex-connectivity form
	only has a meaningful "separating vertex set" interpretation for
	non-adjacent pairs; vertex_connectivity() below only ever calls
	this on non-adjacent pairs, and separately handles the complete-
	graph case (no non-adjacent pairs exist at all) on its own. By the
	max-flow/min-cut theorem, the resulting max flow value from s_out
	to t_in equals the minimum number of nodes whose removal
	disconnects s from t - i.e. exactly Menger's own vertex-
	connectivity between s and t.
*/
real scalar maxflow_vertex_split(real matrix adj, real scalar s, real scalar t){
	real scalar n, N, bignum
	real matrix basecap
	pointer(real matrix) scalar capptr

	n = rows(adj)
	N = 2 * n
	bignum = n + 10
	basecap = build_vertexsplit_basecap(adj, bignum)
	capptr = &basecap
	return(maxflow_vertex_split_shared(capptr, n, bignum, s, t))
}

/*
	build_vertexsplit_basecap(adj, bignum): builds the vertex-split
	capacity matrix's "default" state - every node's own v_in->v_out
	split edge at capacity 1 (as if no particular (s,t) pair were
	being queried yet) plus the full u_out->v_in block from `adj'.
	maxflow_vertex_split_shared() below temporarily raises exactly two
	cells (the query's own s and t) to `bignum' and restores them
	afterward, so this base matrix can be built ONCE per
	fast_min_cut_search() call and reused across all of its O(delta^2)
	max-flow queries instead of rebuilt from `adj' every single time -
	see maxflow_vertex_split_shared()'s own header comment for why
	this matters.
*/
real matrix build_vertexsplit_basecap(real matrix adj, real scalar bignum){
	real scalar n, N, i
	real matrix cap, tempadj

	n = rows(adj)
	N = 2 * n
	cap = J(N, N, 0)
	for (i=1; i<=n; i++) {
		cap[i, n+i] = 1
	}
	tempadj = adj
	_diag(tempadj, 0)
	cap[(n+1)::N, 1::n] = (tempadj :!= 0) :* bignum
	return(cap)
}

/*
	maxflow_vertex_split_shared(capptr, n, bignum, s, t): the actual
	max-flow computation, factored out of maxflow_vertex_split() so
	fast_min_cut_search() can call it directly against a single shared
	base capacity matrix (built once via build_vertexsplit_basecap())
	instead of paying that matrix's own O(n^2) construction cost again
	on every one of its O(delta^2) queries - this was, after the fix
	one unit ago that replaced the interpreted double-loop construction
	with a single vectorized assignment, still the dominant remaining
	cost: the vectorized assignment is itself still O(n^2) work, and
	was still being redone from scratch on every single call. Mutates
	*capptr's two split-edge cells for this specific (s,t) query to
	`bignum' and restores them to 1 before returning, so the shared
	matrix is back to its default state for the next query regardless
	of which (s,t) pair is queried next.
*/
real scalar maxflow_vertex_split_shared(pointer(real matrix) scalar capptr, real scalar n, real scalar bignum, real scalar s, real scalar t){
	real scalar N, maxf, pathflow, pf, u, v
	real matrix flow
	real rowvector parent

	N = 2 * n
	(*capptr)[s, n+s] = bignum
	(*capptr)[t, n+t] = bignum

	flow = J(N, N, 0)
	maxf = 0
	while (bfs_augment(*capptr, flow, n+s, t, parent)) {
		pathflow = bignum
		v = t
		while (v != n+s) {
			u = parent[v]
			pf = (*capptr)[u,v] - flow[u,v]
			if (pf < pathflow) pathflow = pf
			v = u
		}
		v = t
		while (v != n+s) {
			u = parent[v]
			flow[u,v] = flow[u,v] + pathflow
			flow[v,u] = flow[v,u] - pathflow
			v = u
		}
		maxf = maxf + pathflow
	}

	// restore the shared base matrix's default state (split capacity
	// 1 for every node) so the next query, on whatever (s,t) it uses,
	// sees the same base matrix build_vertexsplit_basecap() produced -
	// not a stale bignum left over from this query's own s/t.
	(*capptr)[s, n+s] = 1
	(*capptr)[t, n+t] = 1
	return(maxf)
}

/*
	fast_min_cut_search(adj): finds the graph's global vertex
	connectivity kappa(G) and a witness non-adjacent pair achieving it,
	using the Esfahanian & Hakimi (1984) refinement of Even's algorithm
	- O(delta^2) max-flow calls (delta = minimum degree), independent
	of n, instead of the naive O(n^2) all-non-adjacent-pairs search
	this package used until this harmonisation unit (see
	docs/CERTIFICATION.md - found via a direct, measured performance
	regression: nwkcomponents took 66 SECONDS on a mere 100-node/
	avg-degree-10 random graph, ~4,450 max-flow calls for a case that
	needs at most a few hundred). A huge win specifically for sparse
	networks (delta << n), the overwhelmingly common case for this
	package's own commands, and the ones this fix was found benchmarking
	against.

	By Menger's theorem, kappa(G) is the minimum, over every non-adjacent
	pair, of the local vertex connectivity (min vertex set separating
	them, i.e. maxflow_vertex_split()). Checking literally every pair is
	always correct but wasteful; the Esfahanian-Hakimi theorem proves a
	much smaller set of pairs is provably sufficient:
	  (1) kappa(G) <= delta(G) always (removing all of any vertex's own
	      neighbors isolates it) - an upper bound needing no max-flow
	      call at all.
	  (2) Let v0 be a vertex of minimum degree (delta neighbors). Check
	      local connectivity from v0 to every vertex NOT adjacent to it
	      - O(delta) calls (there are at most n-1-delta such vertices,
	      but critically the ALGORITHM's own correctness bound is
	      O(delta), not O(n) - see (3)).
	  (3) Check local connectivity between every PAIR of v0's own
	      delta neighbors that are not themselves adjacent - O(delta^2)
	      calls. This step is NOT optional (Esfahanian & Hakimi's own
	      proof): a minimum cut smaller than delta can exist entirely
	      "around" v0's neighborhood without involving v0's own
	      non-adjacency to anyone, and (2) alone would miss it.
	  kappa(G) = min of (1), every value from (2), every value from (3).
	A complete graph (delta = n-1) falls out correctly with zero max-flow
	calls: v0 is adjacent to everyone (so (2)'s loop is empty) and every
	pair of v0's n-1 neighbors is also adjacent to each other in a
	complete graph (so (3)'s loop is empty too), leaving kappa = delta =
	n-1 exactly as required - no separate base case needed.

	Returns a 3-element row vector (kappa, best_s, best_t): best_s/
	best_t is the non-adjacent pair whose max-flow computation actually
	achieved the reported minimum (0,0 if the minimum was the plain
	degree bound (1) itself, with no max-flow call ever needed to beat
	it - including the complete-graph case above).
*/
real rowvector fast_min_cut_search(real matrix adj){
	real scalar n, i, j, v0, delta, f, minflow, best_s, best_t, bignum, stamp
	real rowvector degrees, neighbors_v0
	pointer(real colvector) scalar edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge
	real colvector visited, queue, parentEdge

	n = rows(adj)
	degrees = J(1, n, 0)
	for (i=1; i<=n; i++) {
		degrees[i] = sum(adj[i,.] :!= 0)
	}
	delta = min(degrees)
	v0 = 1
	for (i=1; i<=n; i++) {
		if (degrees[i] == delta) {
			v0 = i
			i = n + 1
		}
	}

	minflow = delta
	best_s = 0
	best_t = 0

	// PERFORMANCE FIX (this unit): was built once as a dense (2n)x(2n)
	// base capacity matrix (build_vertexsplit_basecap()) and shared via
	// a pointer across all of this function's own O(delta^2) queries -
	// a real win over rebuilding it from scratch every query (see
	// maxflow_vertex_split_shared()'s own header comment, one unit
	// ago), but each of those O(delta^2) queries still did O(n^2) work
	// internally against that dense matrix - confirmed as the reason
	// nwkcomponents/nwcohesion still did not complete at n=10,000
	// (28GB+/9.5GB+ RAM observed directly before being killed).
	// build_vertexsplit_sparse()/maxflow_sparse_query() below are the
	// sparse-edge-list equivalent of the exact same "build once, share
	// via pointers, patch 2 cells per query" pattern - see their own
	// header comments. Verified byte-for-byte identical flow values
	// against the dense build_vertexsplit_basecap()/maxflow_vertex_
	// split_shared() pair (still kept, unmodified, as
	// cscripts/test_vertex_connectivity.do's own reference oracle)
	// across hundreds of random graphs before trusting this rewire.
	bignum = n + 10
	edgeToP = &edgeTo
	edgeCapP = &edgeCap
	edgeRevP = &edgeRev
	headEdgeP = &headEdge
	nextEdgeP = &nextEdge
	build_vertexsplit_sparse(adj, bignum, edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP)

	// PERFORMANCE FIX (buffer reuse) - see
	// maxflow_sparse_query_buffered()'s own header comment; identical
	// fix as fast_min_cut_search_edges() above, applied here to this
	// function's own O(delta^2) query sequence.
	visited = J(2*n,1,0)
	queue = J(2*n,1,0)
	parentEdge = J(2*n,1,0)
	stamp = 0

	// (2) v0 to every vertex it is NOT adjacent to
	for (i=1; i<=n; i++) {
		if (i != v0 & adj[v0,i] == 0) {
			f = maxflow_sparse_query_buffered(edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP, n, bignum, v0, i, &visited, &queue, &parentEdge, &stamp)
			if (f < minflow) {
				minflow = f
				best_s = v0
				best_t = i
			}
		}
	}

	// (3) every non-adjacent pair among v0's own neighbors
	neighbors_v0 = selectindex(adj[v0,.] :!= 0)
	for (i=1; i<=cols(neighbors_v0); i++) {
		for (j=i+1; j<=cols(neighbors_v0); j++) {
			if (adj[neighbors_v0[i], neighbors_v0[j]] == 0) {
				f = maxflow_sparse_query_buffered(edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP, n, bignum, neighbors_v0[i], neighbors_v0[j], &visited, &queue, &parentEdge, &stamp)
				if (f < minflow) {
					minflow = f
					best_s = neighbors_v0[i]
					best_t = neighbors_v0[j]
				}
			}
		}
	}

	return((minflow, best_s, best_t))
}

/*
	vertex_connectivity(adj): the graph's overall vertex connectivity
	kappa(G) - the minimum number of nodes whose removal disconnects
	the graph or reduces it to a single node. See fast_min_cut_search()
	above for the algorithm and why it replaced this package's earlier
	O(n^2) brute-force search over every non-adjacent pair.
*/
real scalar vertex_connectivity(real matrix adj){
	real rowvector result

	if (rows(adj) <= 1) return(0)
	result = fast_min_cut_search(adj)
	return(result[1])
}

/*
	min_vertex_cutset(adj): a single minimum vertex cutset of the
	graph (there can be several distinct ones of the same minimum
	size; this returns whichever one the underlying max-flow search
	happens to find first, which is all calculate_kcomponents() below
	needs - any minimum cutset works equally well for its own
	recursive splitting). Re-runs the same non-adjacent-pair search
	vertex_connectivity() itself does, but this time keeps the
	winning (s,t) pair's own final flow/capacity state instead of
	discarding it, then extracts the actual cutset from it via the
	standard max-flow/min-cut construction: after the flow is
	maximal, do a BFS from s_out over the *residual* graph (edges
	with cap-flow > 0) - every node reachable this way is on the
	"s side" of the min cut. A node v (v != s,t) whose v_in *is*
	reachable but whose own v_out is *not* is exactly a node whose
	single unit of v_in->v_out capacity is fully used by the flow -
	i.e. a member of the minimum vertex cutset itself. Returns an
	empty (0-column) row vector for a complete graph (no non-adjacent
	pair exists, so there is no meaningful "separating vertex set" at
	all - calculate_kcomponents() itself never calls this in that
	case, since vertex_connectivity() already reports k=n-1 there and
	the recursion stops without needing to cut anything).
*/
real rowvector min_vertex_cutset(real matrix adj){
	// BUGFIX: used to re-run its own O(n^2) all-non-adjacent-pairs
	// search identical to vertex_connectivity()'s own former one -
	// same fix, see fast_min_cut_search()'s own header comment.
	return(min_vertex_cutset_given(adj, fast_min_cut_search(adj)))
}

/*
	min_vertex_cutset_given(adj, search): the actual work of
	min_vertex_cutset() above, taking an already-computed
	fast_min_cut_search() result instead of running its own - added
	this unit so KComponents() (below) can call fast_min_cut_search()
	exactly ONCE per recursion level (it already needs the result for
	vertex_connectivity()'s own check) instead of running it a SECOND
	time from scratch just to extract the cutset, whenever a cut turns
	out to be needed. Each fast_min_cut_search() call pays an
	unavoidable O(n^2) scan of the dense `adj' it's given (see that
	function's own header comment) to build its sparse edge
	representation, so skipping the redundant second call roughly
	halves that per-level cost - confirmed as worth doing directly: a
	10,000-node benchmark run was still taking several minutes even
	after this same unit's sparse max-flow fix, well past what the
	max-flow work alone would explain, before this and the
	component-splitting BFS fix (KComponents()'s own comment below)
	were also applied.
*/
real rowvector min_vertex_cutset_given(real matrix adj, real rowvector search){
	real scalar n, N, bignum, v, i, minflow, best_s, best_t, v0, delta, e
	real rowvector cutset, degrees
	real colvector visited, queue, cutset_col
	real scalar qhead, qtail
	pointer(real colvector) scalar edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP
	real colvector edgeTo, edgeCap, edgeRev, headEdge, nextEdge
	real colvector flow, parentEdge
	real scalar pathflow, pf, erev

	n = rows(adj)
	minflow = search[1]
	best_s = search[2]
	best_t = search[3]

	if (best_s == 0) {
		// The minimum was the plain degree bound itself, with no
		// max-flow call needed to beat it. minflow==0 is the
		// "graph already disconnected" case handled below (not by
		// this branch: kappa==0 with no non-adjacent pair at all is
		// only possible for n<=1, already excluded by every caller).
		// Otherwise, the minimum-degree vertex's own neighbor set is
		// itself always a valid minimum cutset of size delta -
		// removing it isolates that vertex (or reduces the graph to
		// it alone), which is exactly what a vertex cut means here -
		// no max-flow-based extraction needed to find it.
		if (minflow == 0) return(J(1,0,0))
		degrees = J(1, n, 0)
		for (i=1; i<=n; i++) {
			degrees[i] = sum(adj[i,.] :!= 0)
		}
		delta = min(degrees)
		v0 = 1
		for (i=1; i<=n; i++) {
			if (degrees[i] == delta) {
				v0 = i
				i = n + 1
			}
		}
		return(selectindex(adj[v0,.] :!= 0))
	}

	// PERFORMANCE FIX (this unit): re-runs max-flow on the winning pair
	// using the same sparse edge-list representation fast_min_cut_
	// search() now uses, instead of rebuilding a dense (2n)x(2n)
	// capacity matrix - see build_vertexsplit_sparse()/maxflow_sparse_
	// query()'s own header comments. maxflow_sparse_query() itself
	// resets its OWN internal flow array to 0 and restores its two
	// patched capacity cells before returning, so its own flow state
	// cannot be reused for cutset extraction here - the augmenting-
	// path loop is therefore inlined directly against the SAME shared
	// edge arrays instead, keeping this function's own `flow' array
	// alive afterward for the residual-reachability BFS below (the
	// same "keep the final flow state" need the original dense version
	// had for exactly the same reason).
	N = 2*n
	bignum = n + 10
	edgeToP = &edgeTo
	edgeCapP = &edgeCap
	edgeRevP = &edgeRev
	headEdgeP = &headEdge
	nextEdgeP = &nextEdge
	build_vertexsplit_sparse(adj, bignum, edgeToP, edgeCapP, edgeRevP, headEdgeP, nextEdgeP)
	edgeCap[2*best_s-1] = bignum
	edgeCap[2*best_t-1] = bignum

	flow = J(rows(edgeTo), 1, 0)
	while (bfs_augment_sparse(edgeTo, edgeCap, flow, headEdge, nextEdge, N, n+best_s, best_t, &parentEdge)) {
		pathflow = bignum
		v = best_t
		while (v != n+best_s) {
			e = parentEdge[v]
			pf = edgeCap[e] - flow[e]
			if (pf < pathflow) pathflow = pf
			v = edgeTo[edgeRev[e]]
		}
		v = best_t
		while (v != n+best_s) {
			e = parentEdge[v]
			erev = edgeRev[e]
			flow[e] = flow[e] + pathflow
			flow[erev] = flow[erev] - pathflow
			v = edgeTo[erev]
		}
	}

	// BFS the residual graph from best_s's own "out" node, following
	// edge lists instead of scanning a dense row per dequeued node.
	visited = J(N,1,0)
	queue = J(N,1,0)
	qhead = 1
	qtail = 1
	queue[1] = n+best_s
	visited[n+best_s] = 1
	while (qhead <= qtail) {
		v = queue[qhead]
		qhead++
		e = headEdge[v]
		while (e != 0) {
			if ((edgeCap[e]-flow[e])>0 & visited[edgeTo[e]]==0) {
				visited[edgeTo[e]] = 1
				qtail++
				queue[qtail] = edgeTo[e]
			}
			e = nextEdge[e]
		}
	}

	cutset_col = J(0,1,0)
	for (i=1; i<=n; i++) {
		if (i==best_s | i==best_t) continue
		if (visited[i]==1 & visited[n+i]==0) cutset_col = (cutset_col \ i)
	}
	cutset = cutset_col'
	return(cutset)
}

/*
	build_edgelist_csr_dense(adj, euP, evP, rowptrP, colidxP):
	one-time O(n^2) extraction of both representations KComponentsEdges()
	needs from a dense adjacency matrix - a symmetric edge list (eu, ev,
	the same convention build_vertexsplit_sparse() derives internally)
	and a CSR (rowptr, colidx) of the same graph, built directly from
	that edge list rather than re-scanning `adj' a second time.
	Named this short (not build_edgelist_and_csr_from_dense, the first
	choice) after hitting a previously-undocumented Mata constraint the
	hard way: identifiers are capped at 32 characters - a 33-character
	name compiles with "'<name>' found where name expected" at its own
	definition, with no indication length is the problem (confirmed by
	bisecting down to a minimal repro: identical code, only the name
	changed, 32 chars compiles clean and 33 fails identically).
*/
void build_edgelist_csr_dense(real matrix adj,
		pointer(real colvector) scalar euP, pointer(real colvector) scalar evP,
		pointer(real colvector) scalar rowptrP, pointer(real colvector) scalar colidxP){
	real scalar n, m, i, e
	real matrix tempadj
	real colvector nzidx, eu, ev, deg, rowptr, colidx, cursor

	n = rows(adj)
	tempadj = adj
	_diag(tempadj, 0)
	nzidx = selectindex(vec(tempadj) :!= 0)
	// BUGFIX: selectindex() on a genuinely empty match set (e.g. a
	// totally edgeless network, guaranteed for any n=1 network since no
	// off-diagonal entry can exist) returns a 1x0 matrix, not the 0x1
	// empty colvector its normal (m>0) column-preserving return shape
	// would suggest - rows() of that degenerate 1x0 result is 1, not 0,
	// so `m = rows(nzidx)' was wrongly true, dispatching into the
	// mod()/floor() branch below with a 0-element operand and crashing
	// with a Mata conformability error (confirmed directly via an
	// isolated repro: rows()=1, cols()=0, length()=0, for a genuinely
	// empty selectindex() result). length() is robust to this row/column
	// shape ambiguity for an empty result and correctly returns 0.
	m = length(nzidx)
	if (m > 0) {
		eu = mod(nzidx :- 1, n) :+ 1
		ev = floor((nzidx :- 1) :/ n) :+ 1
	}
	else {
		eu = J(0,1,0)
		ev = J(0,1,0)
	}

	deg = J(n,1,0)
	for (e=1; e<=m; e++) deg[eu[e]] = deg[eu[e]] + 1
	rowptr = J(n+1,1,0)
	for (i=1; i<=n; i++) rowptr[i+1] = rowptr[i] + deg[i]
	cursor = rowptr[1::n]
	colidx = J(m,1,0)
	for (e=1; e<=m; e++) {
		colidx[cursor[eu[e]]+1] = ev[e]
		cursor[eu[e]] = cursor[eu[e]] + 1
	}

	(*euP) = eu
	(*evP) = ev
	(*rowptrP) = rowptr
	(*colidxP) = colidx
}

/*
	csr_neighbors(rowptr, colidx, u): u's neighbor list from a CSR,
	guarding against Mata's a::b range operator returning a DESCENDING
	sequence (not empty) when a>b - see fast_min_cut_search_edges()'s
	own header/inline comment for the direct confirmation ("6::5" is
	(6,5)) and why a degree-0 node makes this guard necessary.
*/
real rowvector csr_neighbors(real colvector rowptr, real colvector colidx, real scalar u){
	if (rowptr[u]+1 <= rowptr[u+1]) return(colidx[(rowptr[u]+1)::rowptr[u+1]]')
	return(J(1,0,0))
}

/*
	nw_csr_from_edges(n, eu, ev, rowptrP, colidxP): the CSR of the arc list
	(eu, ev) - rows in node order, each row's entries in the order the arcs
	come, exactly what build_edgelist_csr_dense() builds - without its
	element-by-element loops.
*/
void nw_csr_from_edges(real scalar n, real colvector eu, real colvector ev,
		pointer(real colvector) scalar rowptrP, pointer(real colvector) scalar colidxP){
	real scalar m, g
	real colvector o, es, starts, cnt, deg

	m = rows(eu)
	deg = J(n, 1, 0)
	if (m > 0){
		o = order((eu, (1::m)), (1, 2))
		es = eu[o]
		starts = nw_which((es :!= (0 \ es[|1 \ m-1|])))
		g = rows(starts)
		cnt = (g > 1 ? starts[|2 \ g|] : J(0, 1, 0)) \ (m + 1)
		cnt = cnt - starts
		deg[es[starts]] = cnt
		(*colidxP) = ev[o]
	}
	else {
		(*colidxP) = J(0, 1, 0)
	}
	(*rowptrP) = 0 \ runningsum(deg)
}

/*
	KComponentsEdges(nfull, eu, ev, rowptr, colidx, nodeset, k): the
	edge-list/CSR-native equivalent of KComponents() above - identical
	algorithm (see that function's own header comment for the full
	explanation of the recursive cut-and-recurse decomposition), but
	every step here costs time proportional to the CURRENT node set's
	own edges, never O(n_level^2). `eu'/`ev'/`rowptr'/`colidx' describe
	the ORIGINAL full graph (node IDs 1..nfull) and are identical at
	every recursion depth - only `nodeset' changes.
*/
real matrix KComponentsEdges(real scalar nfull, real colvector eu, real colvector ev,
		real colvector rowptr, real colvector colidx,
		real rowvector nodeset, real scalar k){
	real matrix results, childresults
	real rowvector idx, cutset, cutset_orig, remaining, comp_of, newnodeset
	real rowvector queue, remainingInd, candidates, search, inIdx, localMap, nbrs_u
	real scalar n, conn, i, c, ncomp, is_cut, node0, u, w, nc, m
	real scalar qhead, qtail
	real colvector eu_local, ev_local, keep

	n = cols(nodeset)
	idx = selectindex(nodeset)
	results = J(0, n, 0)

	if (length(idx) < k+1) {
		return(results)
	}

	// Filter the ORIGINAL edge list down to just this level's own node
	// set, renumbered to a local 1..|idx| index space -
	// O(m_full) (m_full = the ORIGINAL graph's total edge count, fixed
	// for the whole recursion), not O(n_level^2).
	inIdx = J(1, nfull, 0)
	inIdx[idx] = J(1, cols(idx), 1)
	localMap = J(1, nfull, 0)
	localMap[idx] = (1::cols(idx))'

	m = rows(eu)
	if (m > 0) keep = selectindex(inIdx[eu]' :& inIdx[ev]')
	else keep = J(0,1,0)
	if (rows(keep) > 0) {
		eu_local = localMap[eu[keep]]'
		ev_local = localMap[ev[keep]]'
	}
	else {
		eu_local = J(0,1,0)
		ev_local = J(0,1,0)
	}

	// vertex_connectivity(sub)'s own n<=1 short-circuit is reproduced
	// implicitly: fast_min_cut_search_edges() itself already returns
	// (0,0,0) for a 1-node input with no non-adjacent-pair loop ever
	// executing (same behavior as fast_min_cut_search(), verified
	// directly).
	// PERFORMANCE FIX (this unit): passes `k' as fast_min_cut_search_
	// edges()'s own early-exit target - KComponentsEdges() only needs
	// to know whether conn is below its OWN fixed target k, not the
	// exact global minimum, and only needs SOME sub-k cutting pair, not
	// the smallest one (see that function's own header comment for the
	// full explanation and the measured cause: a near-isolated node's
	// "every non-neighbor" scan is O(n), not O(delta), and was
	// confirmed directly as the actual 70+-second-per-level cost this
	// fixes). The "conn >= k, whole set qualifies" branch just below is
	// completely unaffected - the early exit only ever fires once
	// minflow is already known to be below k, which cannot happen on a
	// branch that reports conn >= k.
	if (NativeGraphAvailable()) search = nw_kconn_search_native(cols(idx), eu_local, ev_local, k)
	else search = fast_min_cut_search_edges(cols(idx), eu_local, ev_local, k)
	conn = search[1]
	if (conn >= k) {
		results = nodeset
		return(results)
	}

	// min_vertex_cutset_edges_given() is guaranteed to return a
	// genuinely non-empty cutset at this point - same short, exact
	// argument as KComponents()'s own (now-removed) inline comment
	// made for the dense version: reaching this line already proves
	// `conn < k' on a node set with `length(idx) >= k+1', which rules
	// out `sub' being complete (a complete s-node graph has
	// connectivity s-1, and s-1<k together with s>=k+1 is impossible),
	// so a non-adjacent pair always exists for it to search over.
	cutset = min_vertex_cutset_edges_given(cols(idx), eu_local, ev_local, search)
	cutset_orig = J(1,0,0)
	for (i=1; i<=cols(cutset); i++) {
		cutset_orig = (cutset_orig, idx[cutset[i]])
	}

	remaining = J(1,0,0)
	for (i=1; i<=cols(idx); i++) {
		is_cut = 0
		for (c=1; c<=cols(cutset_orig); c++) {
			if (idx[i]==cutset_orig[c]) is_cut = 1
		}
		if (is_cut==0) remaining = (remaining, idx[i])
	}

	// Connected components of "remaining", walking the ORIGINAL
	// graph's own CSR (O(degree(u)) per dequeued node) instead of a
	// dense row - remainingInd/comp_of are indexed by ORIGINAL node ID
	// (0..nfull), matching the CSR's own numbering directly.
	remainingInd = J(1, n, 0)
	if (cols(remaining) > 0) remainingInd[remaining] = J(1, cols(remaining), 1)

	comp_of = J(1, n, 0)
	ncomp = 0
	for (i=1; i<=cols(remaining); i++) {
		node0 = remaining[i]
		if (comp_of[node0] != 0) continue
		ncomp++
		queue = J(1, cols(remaining), 0)
		qhead = 1
		qtail = 1
		queue[1] = node0
		comp_of[node0] = ncomp
		while (qhead <= qtail) {
			u = queue[qhead]
			qhead++
			nbrs_u = csr_neighbors(rowptr, colidx, u)
			candidates = select(nbrs_u, remainingInd[nbrs_u] :& (comp_of[nbrs_u] :== 0))
			nc = cols(candidates)
			for (c=1; c<=nc; c++) {
				w = candidates[c]
				comp_of[w] = ncomp
				qtail++
				queue[qtail] = w
			}
		}
	}

	for (c=1; c<=ncomp; c++) {
		newnodeset = J(1, n, 0)
		for (i=1; i<=n; i++) {
			if (comp_of[i]==c) newnodeset[i] = 1
		}
		for (i=1; i<=cols(cutset_orig); i++) {
			newnodeset[cutset_orig[i]] = 1
		}
		childresults = KComponentsEdges(nfull, eu, ev, rowptr, colidx, newnodeset, k)
		results = results \ childresults
	}
	return(results)
}
/*
	KComponents(origadj, nodeset, k): the recursive vertex-connectivity
	decomposition underlying both k-components (Kanevsky 1993) and, in
	its full generalized/all-levels form, Moody & White's (2003)
	cohesive blocking - this implements it for one specific target
	level k, not the full recursive-hierarchy-across-all-levels version
	(see nwkcomponents.ado's own doc header for why that scoping choice
	was made). `nodeset' is a 0/1 row vector over the *original* full
	node set (1..cols(nodeset)), not a locally-reindexed subset - kept
	this way throughout the recursion (mirroring BronKerbosch()'s/
	KPlex()'s own R/P/X indicator-vector convention) specifically so
	every result, at any recursion depth, is already a directly
	comparable/stackable row of the same width, with no re-indexing
	needed when building the final results matrix.

	Algorithm: compute the induced subgraph's own vertex connectivity.
	If it already meets the target k, the whole current node set
	qualifies - report it and stop recursing this branch (a k-component
	is, by definition, a MAXIMAL node set with connectivity >= k; once
	a set qualifies, nothing about descending further into subsets of
	it is meaningful for a fixed target k). Otherwise, find a minimum
	vertex cutset (smaller than k, by construction, since a qualifying
	connectivity was just ruled out), remove it, split the remainder
	into its own connected components, and recurse into each
	(component + cutset) node set - re-adding the cutset's own nodes to
	every resulting branch, not just one, matching the standard
	Moody-White convention that cutpoints/cutsets remain shared members
	of whatever cohesive sub-blocks their removal reveals, rather than
	being assigned to just one side. A node set smaller than k+1 nodes
	is pruned immediately without even computing its own connectivity
	(the maximum possible connectivity of an s-node graph is s-1, so no
	set that small could ever reach a target of k).
*/
real matrix KComponents(real matrix origadj, real rowvector nodeset, real scalar k){
	real scalar nfull
	real colvector eu, ev, rowptr, colidx

	// PERFORMANCE FIX (this unit): KComponents() is now a thin, one-time
	// setup wrapper around KComponentsEdges() below, which does the
	// entire recursion sparsely (never touching a dense matrix at any
	// level). Before this fix, EVERY recursion level re-derived a fresh
	// dense n_level-by-n_level submatrix (origadj indexed by the current
	// node subset twice) and re-scanned it via fast_min_cut_search()'s
	// own O(n^2) vec()/selectindex() extraction - fine for a single top-level call,
	// but confirmed directly (a 10,000-node benchmark network) that a
	// graph needing several SEQUENTIAL small cuts before its "remaining"
	// portion stabilizes pays that near-full-size O(n^2) cost once per
	// cut, compounding badly (79.9 seconds at n=5,000 for ~7 such
	// levels, even after this same unit's earlier sparse max-flow and
	// vectorized component-BFS fixes). Extracting the edge list AND a
	// CSR adjacency ONCE here, up front - both O(n^2)/O(n+m)
	// respectively, paid exactly once regardless of how many recursion
	// levels follow - lets every level's own work scale with that
	// level's own edge count instead.
	nfull = cols(nodeset)
	build_edgelist_csr_dense(origadj, &eu, &ev, &rowptr, &colidx)
	return(KComponentsEdges(nfull, eu, ev, rowptr, colidx, nodeset, k))
}

/*
	CohesionHierarchy(origadj, nodeset): the full, multi-level Moody-White
	(2003) recursive cohesive-blocking decomposition, built directly on top
	of the existing single-level KComponents()/vertex_connectivity()
	primitives (nwkcomponents.ado's own doc header explicitly frames this
	as "a natural, separate follow-on built on the same k(int)-level
	primitive" - this is that follow-on). Returns one row per cohesive
	block found anywhere in the hierarchy (at any depth): column 1 is that
	block's own ACTUAL vertex connectivity (not merely the level it was
	searched for - see below), columns 2..cols(origadj)+1 are its 0/1
	membership indicator over the full original node set.

	Algorithm: compute `nodeset''s own actual connectivity kappa via
	vertex_connectivity() and record (kappa, nodeset) as one block of the
	hierarchy unconditionally - this differs from KComponents() itself,
	which only ever reports sets meeting a REQUESTED target k; here every
	visited node set is reported, at whatever its own true kappa turns out
	to be, since the whole point of the hierarchy is to expose the nesting
	structure across ALL levels, not just one. If `nodeset' is too small to
	possibly contain a (kappa+1)-connected subset (fewer than kappa+2
	nodes - the minimum size a (kappa+1)-connected subgraph could have),
	recursion stops here. Otherwise, KComponents(origadj, nodeset, kappa+1)
	finds every maximal (kappa+1)-or-better-connected child block within
	`nodeset', and each becomes its own recursive call - note a child's
	own reported kappa can turn out to be strictly greater than kappa+1
	(KComponents only guarantees >= the requested target, not equality),
	which is expected and matches a well-documented real property of
	structural cohesion: the hierarchy can skip levels.

	Termination: guaranteed, and needs no defensive equality check against
	`nodeset' itself (contrast KComponents()'s own recursion, which does
	need such reasoning - see its header comment) because every child
	returned by KComponents(origadj, nodeset, kappa+1) is, by that
	function's own contract, a set with connectivity >= kappa+1 - strictly
	greater than `nodeset''s own just-computed connectivity kappa - so a
	child can never be identical to `nodeset' (same node set would mean
	same connectivity). Each recursive call therefore strictly increases
	the target connectivity level, which is bounded above by n-1, so the
	recursion depth is finite regardless of graph structure. A `nodeset'
	with zero qualifying children (KComponents returns 0 rows - no subset
	reaches kappa+1) simply contributes no further rows, via the ordinary
	empty-loop behaviour below; no special case needed.
*/
real matrix CohesionHierarchy(real matrix origadj, real rowvector nodeset){
	real matrix results, childresults, sub, kcomps
	real rowvector idx
	real scalar kappa, i

	idx = selectindex(nodeset)
	sub = origadj[idx, idx]
	kappa = vertex_connectivity(sub)
	results = (kappa, nodeset)

	if (length(idx) < kappa + 2) {
		return(results)
	}

	kcomps = KComponents(origadj, nodeset, kappa + 1)
	for (i=1; i<=rows(kcomps); i++) {
		childresults = CohesionHierarchy(origadj, kcomps[i,.])
		results = results \ childresults
	}
	return(results)
}


/* -------------------------------------------------------------------- */
/*
	Native combinatorial kernels (native/nwcomb.h, nwcomb2.h): dispatcher and
	thin wrappers for nwcohesion, nwfactions, nwlambda, nwmotifs,
	nw2clustering, nwnclique, nwnclan and nwkplex. The NWdef methods and
	nw2clustering.ado call the kernels when nwg_comb_ok() says the plugin
	of this platform has them, and keep their older Mata code otherwise
	(a platform whose plugin has not been rebuilt yet still works, only
	slowly).

	nwg_comb(alg, n, ties, nodevals, par, aux, status) sends the ties (rows
	ego, alter[, weight]; 1-based) and optional per-node values to the
	plugin in a scratch frame and returns the result matrix; aux receives
	the scalars __nwg_a1..a4 the kernel published and status its status
	(0 ok, 1 result limit exceeded, 2 out of memory, 3 time limit).
*/
real scalar nwg_comb_ok()
{
	external real scalar nwg_comb_state
	real scalar rc

	if (nwg_comb_state != .) return(nwg_comb_state)
	nwg_comb_state = 0
	if (!NativeGraphAvailable()) return(0)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	st_numscalar("__nwg_ver", .)
	rc = _stata("capture plugin call nwgraph_native, " + char(34) + "100 0 0 0 0" + char(34), 1)
	if (nwg_scalar("__nwg_ver") != .) {
		if (nwg_scalar("__nwg_ver") >= 2) nwg_comb_state = 1
	}
	return(nwg_comb_state)
}

/*
	The plugin generation of this platform's binary: 0 when it has no combinatorial kernels, 2 for the
	original set (codes 3..9), 3 when it also has the triad balance (22) and bipartite matching (23).
	A platform whose plugin is older keeps the Mata code of nwbalance/nwmatching, slowly.
*/
real scalar nwg_comb_version()
{
	if (!nwg_comb_ok()) return(0)
	return(nwg_scalar("__nwg_ver"))
}

/* triad balance, native: n x 2 (closed triads, balanced closed triads) per node from the stored ties */
real matrix nwg_balance(real scalar n, real matrix el)
{
	real rowvector aux
	real scalar st
	real matrix res

	res = nwg_comb(22, n, el, J(0, 1, .), J(1, 0, .), aux, st)
	if (st != 0) nwg_fail(st, "nwbalance")
	return(res)
}

/*
	Prepares a square matrix for combining the two directions of every pair: where one direction is missing and the
	other is an OBSERVED TIE (not 0), the missing cell takes the tie's value (partner = 1; for max and mean) or 0
	(partner = 0; for sum), so that the observed tie is not lost.  A pair with both directions missing, or with one
	missing and the other 0, stays missing: whether it has a tie is not known (nwset, undirected declares a missing tie
	of an edge list by one row, and the other direction is 0).  Row by row, no n x n temporaries.
*/
void nw_sym_gapfill(real matrix E, real scalar partner)
{
	real scalar i, n
	real rowvector rw, cl, a, b

	n = rows(E)
	if (n < 2 | n != cols(E)) return
	for (i = 1; i < n; i++) {
		rw = E[i, (i+1)..n]
		cl = E[(i+1)..n, i]'
		if (!hasmissing(rw) & !hasmissing(cl)) continue
		a = (rw :>= .) :& (cl :< .) :& (cl :!= 0)
		b = (cl :>= .) :& (rw :< .) :& (rw :!= 0)
		if (any(a)) E[i, selectindex(a) :+ i] = (partner ? select(cl, a) : J(1, sum(a), 0))
		if (any(b)) E[selectindex(b)' :+ i, i] = (partner ? select(rw, b)' : J(sum(b), 1, 0))
	}
}

/*
	Symmetric weighted pairs of an edgelist() result for the community routines: one row (i, j, w) per
	pair i < j with the weight get_matrix_mod(val, 0) gives it, the larger of the two directed cells
	(a missing cell counts as 0); with val = 0 the weight is 1 for a positive larger cell.  Loops are left
	out, pairs of weight 0 too.
*/
real matrix nwg_symweights(real scalar n, real matrix el, real scalar val)
{
	real matrix p
	real colvector lo, hi, w, key, o, ks, ws, first, f, nxt, wm, keep

	if (rows(el) == 0) return(J(0, 3, 0))
	p = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .))
	if (rows(p) == 0) return(J(0, 3, 0))
	lo = rowmin(p[., (1, 2)])
	hi = rowmax(p[., (1, 2)])
	w = p[., 3]
	key = lo :* (n + 1) :+ hi
	o = order(key, 1)
	ks = key[o]
	ws = w[o]
	// (one tie only: the range 2 \ rows(ks) would be invalid)
	first = (rows(ks) > 1 ? 1 \ (ks[|2 \ rows(ks)|] :!= ks[|1 \ rows(ks) - 1|]) : 1)
	f = selectindex(first)
	nxt = J(rows(f), 1, 0)
	keep = selectindex(f :< rows(ks))
	if (rows(keep) > 0) {
		nxt[keep] = (ks[f[keep] :+ 1] :== ks[f[keep]]) :* ws[f[keep] :+ 1]
	}
	wm = rowmax((ws[f], nxt))
	if (val == 0) wm = (wm :> 0)
	keep = selectindex(wm :!= 0)
	if (rows(keep) == 0) return(J(0, 3, 0))
	key = ks[f[keep]]
	lo = floor(key :/ (n + 1))
	return((lo, key :- lo :* (n + 1), wm[keep]))
}

/*
	Networks with more nodes than this go through the routes that work on the list of ties instead of an n x n matrix
	where the two give the same result up to rounding (nwcoreperiphery).  2,000 unless a test sets the external
	scalar nw_sparse_min_nodes (to 0 to force those routes on small networks).
*/
real scalar nw_sparse_min_nodes()
{
	pointer scalar pe

	pe = findexternal("nw_sparse_min_nodes_x")
	if (pe == NULL) return(2000)
	return(*pe)
}

/* Louvain communities, native: the community (1..k) of every node from the symmetric pairs (i, j, w), i < j */
real colvector nwg_louvain(real scalar n, real matrix pairs, real scalar resolution)
{
	real rowvector aux
	real scalar st
	real matrix res

	res = nwg_comb(24, n, pairs, J(0, 1, .), (resolution), aux, st)
	if (st != 0) nwg_fail(st, "nwcommunity")
	return(res[., 1])
}

/*
	Distance sums of every node, native (kernel 25; needs a plugin of generation 5): n x 3 = (sum of the distances to
	the nodes that can be reached, number of those nodes, sum of alpha^distance).  reverse = 1 searches along the
	in-ties.  Unvalued: every tie above 0 is a step, as in the distance matrix of nwgeodesic.
*/
real matrix nwg_distsums(real scalar n, real matrix el, real scalar reverse, real scalar alpha)
{
	real rowvector aux
	real scalar st
	real matrix res

	res = nwg_comb(25, n, el, J(0, 1, .), (reverse, alpha, max((1, st_numscalar("c(processors)")))), aux, st)
	if (st != 0) nwg_fail(st, "distance sums")
	return(res)
}

/*
	Newman modularity of a membership vector on the symmetric pairs (i, j, w), i < j: the sparse form of
	Modularity() (communities are the integers 1..max(membership); nodes with any other value belong to none).
*/
real scalar nw_modularity_pairs(real scalar n, real matrix pairs, real matrix membership, real scalar resolution)
{
	real colvector mem, k, ids, ww, o, so, lab, inw, tot, c, lw
	real matrix info
	real scalar ncomm, m2, q, i

	mem = vec(membership)
	if (rows(pairs) == 0) return(0)
	ids = pairs[., 1] \ pairs[., 2]
	ww = pairs[., 3] \ pairs[., 3]
	o = order(ids, 1)
	so = ids[o]
	info = panelsetup(so, 1)
	k = J(n, 1, 0)
	k[so[info[., 1]]] = panelsum(ww[o], info)
	m2 = sum(k)
	if (m2 == 0) return(0)
	ncomm = max(mem)
	if (ncomm == . | ncomm < 1) return(0)
	inw = J(ncomm, 1, 0)
	tot = J(ncomm, 1, 0)
	lab = mem[pairs[., 1]]
	c = selectindex((lab :== mem[pairs[., 2]]) :& (lab :== floor(lab)) :& (lab :>= 1) :& (lab :<= ncomm))
	if (rows(c) > 0) {
		lw = lab[c]
		ww = pairs[c, 3]
		o = order(lw, 1)
		so = lw[o]
		ww = ww[o]
		info = panelsetup(so, 1)
		inw[so[info[., 1]]] = 2 :* panelsum(ww, info)
	}
	c = selectindex((mem :== floor(mem)) :& (mem :>= 1) :& (mem :<= ncomm))
	if (rows(c) > 0) {
		lw = mem[c]
		ww = k[c]
		o = order(lw, 1)
		so = lw[o]
		ww = ww[o]
		info = panelsetup(so, 1)
		tot[so[info[., 1]]] = panelsum(ww, info)
	}
	q = 0
	for (i = 1; i <= ncomm; i++) {
		if (tot[i] != 0 | inw[i] != 0) q = q + inw[i] - resolution * tot[i]^2 / m2
	}
	return(q / m2)
}

/*
	Two-mode networks: Barber's (2007) bipartite modularity of a membership vector on the symmetric pairs
	(i, j, w), i < j, with md the mode (1 or 2) of every node:
		Q_B = (1/m) sum_C [ e_C - resolution * K1_C * K2_C / m ]
	m is the total weight of the cross-mode ties, e_C the weight of the ties inside community C, K1_C (K2_C) the
	degree sum of the mode-1 (mode-2) nodes of C.  Ties between nodes of the same mode do not exist and are
	ignored.  Same convention as bipartite::computeModules (binary case) and tnet/igraph users who evaluate
	Barber's Q by hand.
*/
real scalar nw_modularity_bip(real scalar n, real matrix pairs, real colvector md, real matrix membership, real scalar resolution)
{
	real matrix p
	real colvector mem, K1, K2, inw
	real scalar m, ncomm, r, i, j, w

	p = select(pairs, (md[pairs[., 1]] :!= md[pairs[., 2]]) :& (pairs[., 3] :< .) :& (pairs[., 3] :!= 0))
	if (rows(p) == 0) return(0)
	m = sum(p[., 3])
	mem = vec(membership)
	ncomm = max(mem)
	if (ncomm == . | ncomm < 1) return(0)
	K1 = J(ncomm, 1, 0)
	K2 = J(ncomm, 1, 0)
	inw = J(ncomm, 1, 0)
	for (r = 1; r <= rows(p); r++) {
		i = p[r, 1]
		j = p[r, 2]
		w = p[r, 3]
		if (md[i] != 1) {
			i = p[r, 2]
			j = p[r, 1]
		}
		// i is the mode-1 end, j the mode-2 end
		if (mem[i] < . & mem[i] >= 1 & mem[i] <= ncomm) K1[mem[i]] = K1[mem[i]] + w
		if (mem[j] < . & mem[j] >= 1 & mem[j] <= ncomm) K2[mem[j]] = K2[mem[j]] + w
		if (mem[i] == mem[j] & mem[i] < . & mem[i] >= 1 & mem[i] <= ncomm) inw[mem[i]] = inw[mem[i]] + w
	}
	return((sum(inw) - resolution * sum(K1 :* K2) / m) / m)
}

/*
	Louvain-type search for the partition that maximises Barber's bipartite modularity (see nw_modularity_bip).
	Phase 1 moves one node at a time to the neighbouring community with the largest gain
		gain(i -> C) = k_i,C / m - resolution * (a_i * B_C + b_i * A_C) / m^2
	where a_i (b_i) is the mode-1 (mode-2) degree of the (super-)node i and A_C, B_C the mode-1 and mode-2 degree
	sums of C; phase 2 merges the communities into super-nodes (carrying a, b) and repeats until nothing moves.
	Same scheme as Louvain() with the bipartite null model in place of Newman's.  Returns the community (1..k)
	of every node.
*/
real colvector nw_louvain_bip1(real scalar n, real matrix pairs, real colvector md, real scalar res, real scalar rnd, real colvector init)
{
	real matrix p, info
	real colvector a, b, deg, src, dst, wt, final, comm, Ac, Bc, kin, touched, ptr, nbr, wgt, o, ei, ej, ew, cnt
	real colvector cs, cd, keep, A2, B2, lo, hi, key, so, ww, newsrc, newdst, neww, ord
	real scalar hasinit, lvl, m, N, r, ii, i, ci, c, q, nt, t, best, g, bestg, moved, anymove, sweep, K

	p = select(pairs, (md[pairs[., 1]] :!= md[pairs[., 2]]) :& (pairs[., 3] :> 0) :& (pairs[., 3] :< .))
	if (rows(p) == 0 | n <= 1) return((1::n))
	m = sum(p[., 3])
	deg = J(n, 1, 0)
	for (r = 1; r <= rows(p); r++) {
		deg[p[r, 1]] = deg[p[r, 1]] + p[r, 3]
		deg[p[r, 2]] = deg[p[r, 2]] + p[r, 3]
	}
	a = deg :* (md :== 1)
	b = deg :* (md :== 2)
	src = p[., 1]
	dst = p[., 2]
	wt = p[., 3]
	N = n
	final = (1::n)
	hasinit = (rows(init) == n)
	lvl = 0
	while (1) {
		// adjacency lists of the level graph
		ei = src \ dst
		ej = dst \ src
		ew = wt \ wt
		o = order(ei, 1)
		ei = ei[o]
		nbr = ej[o]
		wgt = ew[o]
		cnt = J(N, 1, 0)
		for (r = 1; r <= rows(ei); r++) cnt[ei[r]] = cnt[ei[r]] + 1
		ptr = J(N + 1, 1, 1)
		for (i = 1; i <= N; i++) ptr[i + 1] = ptr[i] + cnt[i]
		comm = (1::N)
		Ac = a
		Bc = b
		if (lvl == 0 & hasinit) {
			// start from the partition given (the search is repeated from its own result)
			comm = init
			Ac = J(N, 1, 0)
			Bc = J(N, 1, 0)
			for (i = 1; i <= N; i++) {
				Ac[comm[i]] = Ac[comm[i]] + a[i]
				Bc[comm[i]] = Bc[comm[i]] + b[i]
			}
		}
		kin = J(N, 1, 0)
		touched = J(N, 1, 0)
		moved = 0
		anymove = 1
		sweep = 0
		while (anymove & sweep < 100) {
			anymove = 0
			sweep++
			ord = (rnd ? unorder(N) : (1::N))
			for (ii = 1; ii <= N; ii++) {
				i = ord[ii]
				ci = comm[i]
				Ac[ci] = Ac[ci] - a[i]
				Bc[ci] = Bc[ci] - b[i]
				nt = 0
				for (q = ptr[i]; q < ptr[i + 1]; q++) {
					c = comm[nbr[q]]
					if (kin[c] == 0) {
						nt++
						touched[nt] = c
					}
					kin[c] = kin[c] + wgt[q]
				}
				best = ci
				bestg = kin[ci] / m - res * (a[i] * Bc[ci] + b[i] * Ac[ci]) / (m * m)
				for (t = 1; t <= nt; t++) {
					c = touched[t]
					g = kin[c] / m - res * (a[i] * Bc[c] + b[i] * Ac[c]) / (m * m)
					if (g > bestg + 1e-12) {
						bestg = g
						best = c
					}
				}
				for (t = 1; t <= nt; t++) kin[touched[t]] = 0
				comm[i] = best
				Ac[best] = Ac[best] + a[i]
				Bc[best] = Bc[best] + b[i]
				if (best != ci) {
					anymove = 1
					moved = 1
				}
			}
		}
		if (moved == 0 & !(lvl == 0 & hasinit)) break
		comm = nw_community_denserelabel(comm)
		lvl++
		K = max(comm)
		final = comm[final]
		cs = comm[src]
		cd = comm[dst]
		keep = selectindex(cs :!= cd)
		if (rows(keep) == 0) break
		A2 = J(K, 1, 0)
		B2 = J(K, 1, 0)
		for (i = 1; i <= N; i++) {
			A2[comm[i]] = A2[comm[i]] + a[i]
			B2[comm[i]] = B2[comm[i]] + b[i]
		}
		lo = rowmin((cs[keep], cd[keep]))
		hi = rowmax((cs[keep], cd[keep]))
		key = lo :* (K + 1) :+ hi
		o = order(key, 1)
		so = key[o]
		ww = wt[keep]
		ww = ww[o]
		info = panelsetup(so, 1)
		neww = panelsum(ww, info)
		key = so[info[., 1]]
		newsrc = floor((key :- 1) :/ (K + 1))
		newdst = key :- newsrc :* (K + 1)
		src = newsrc
		dst = newdst
		wt = neww
		a = A2
		b = B2
		N = K
	}
	return(nw_community_denserelabel(final))
}

/*
	Robins and Alexander (2004) global clustering of a binary biadjacency matrix B: 4 * C4 / L3, with C4 the number
	of 4-cycles and L3 the number of paths of length 3 (L3 = sum over the ties of (k_i - 1)(k_j - 1)).  Returns
	(coefficient, C4, L3).  Opsahl's (2013) coefficient (nw2clustering default, tnet::clustering_tm) is a
	different quantity.
*/
real rowvector nw_robins_alexander(real matrix B)
{
	real colvector kr, kc
	real matrix S
	real scalar n, s, e, i, bs, c4, l3, ra

	n = rows(B)
	kr = rowsum(B)
	kc = colsum(B)'
	l3 = sum((B :* ((kr :- 1) * (kc :- 1)')))
	c4 = 0
	bs = max((1, floor(4e6 / max((n, 1)))))
	for (s = 1; s <= n; s = s + bs) {
		e = min((n, s + bs - 1))
		S = B[|s, 1 \ e, .|] * B'
		for (i = s; i <= e; i++) {
			if (i < n) c4 = c4 + sum(S[i - s + 1, (i + 1)..n] :* (S[i - s + 1, (i + 1)..n] :- 1) :/ 2)
		}
	}
	ra = .
	if (l3 > 0) ra = 4 * c4 / l3
	return((ra, c4, l3))
}

/*
	Same-mode similarity or dissimilarity of the nodes of a two-mode network (nwsimilar, nwdissimilar): the profile of
	a node is its row over the nodes of the OTHER mode, so two persons are compared over the groups they belong to
	(R: sna::sedist and cor(t(B)) on the biadjacency matrix B, igraph::similarity).  Pairs of nodes from different
	modes are not compared (missing).  net is the square matrix (missing cells = no tie), md the mode (1 or 2) of
	every node; type is one of
		similarity:    pearson, matches (share of the other-mode nodes on which both agree), hamming (number of
		               agreements), jaccard, crossproduct (sum of the products of the tie values)
		dissimilarity: euclidean, manhatten, nonmatches (1 - matches), dhamming (number of disagreements),
		               djaccard (1 - jaccard)
	Binary measures count a tie wherever the value is not 0; pearson, crossproduct, euclidean and manhatten use the
	tie values.
*/
real matrix nw_twomode_profile(real matrix net, real colvector md, string scalar type)
{
	real matrix W, R, B, Bb, S, Z, D
	real colvector idx, oth, kb, nz, sq
	real scalar n, m, c, r, i

	n = rows(net)
	W = editmissing(net, 0)
	_diag(W, 0)
	R = J(n, n, .)
	for (m = 1; m <= 2; m++) {
		idx = selectindex(md :== m)
		oth = selectindex(md :!= m)
		r = rows(idx)
		c = rows(oth)
		if (r == 0 | c == 0) continue
		B = W[idx, oth]
		Bb = (B :!= 0)
		kb = rowsum(Bb)
		S = Bb * Bb'
		if (type == "crossproduct") D = B * B'
		else if (type == "matches") D = (c :- kb * J(1, r, 1) :- J(r, 1, 1) * kb' :+ 2 :* S) :/ c
		else if (type == "hamming") D = c :- kb * J(1, r, 1) :- J(r, 1, 1) * kb' :+ 2 :* S
		else if (type == "jaccard") D = S :/ (kb * J(1, r, 1) :+ J(r, 1, 1) * kb' :- S)
		else if (type == "nonmatches") D = (kb * J(1, r, 1) :+ J(r, 1, 1) * kb' :- 2 :* S) :/ c
		else if (type == "dhamming") D = kb * J(1, r, 1) :+ J(r, 1, 1) * kb' :- 2 :* S
		else if (type == "djaccard") D = 1 :- S :/ (kb * J(1, r, 1) :+ J(r, 1, 1) * kb' :- S)
		else if (type == "euclidean") {
			sq = rowsum(B :^ 2)
			D = sq * J(1, r, 1) :+ J(r, 1, 1) * sq' :- 2 :* (B * B')
			D = sqrt(D :* (D :> 0))
		}
		else if (type == "manhatten") {
			D = J(r, r, 0)
			for (i = 1; i <= r; i++) D[i, .] = rowsum(abs(B[i, .] :- B))'
		}
		else if (type == "pearson") {
			Z = B :- rowsum(B) :/ c
			nz = sqrt(rowsum(Z :^ 2))
			D = (Z * Z') :/ (nz * nz')
		}
		else _error(3498, "nw_twomode_profile: unknown type " + type)
		R[idx, idx] = D
	}
	return(R)
}

/*
	Borgatti and Everett (1997): the largest possible betweenness of a node of a mode with n nodes in a two-mode
	network whose other mode has m nodes.
*/
real scalar nw_be_maxbetween(real scalar n, real scalar m)
{
	real scalar s, t

	s = floor((n - 1) / m)
	t = n - 1 - s * m
	return((m^2 * (s + 1)^2 + m * (s + 1) * (2 * t - s - 1) - t * (2 * s - t + 3)) / 2)
}

/*
	nw_louvain_bip1() from `nstart' starting orders (the first visits the nodes in their order, the others in random
	order) and keeps the partition with the largest Barber modularity; the greedy search is order dependent.
*/
real colvector nw_louvain_bip(real scalar n, real matrix pairs, real colvector md, real scalar res, real scalar nstart)
{
	real colvector best, cur, nxt
	real scalar bq, cq, nq, r, it

	best = nw_louvain_bip1(n, pairs, md, res, 0, J(0, 1, .))
	bq = nw_modularity_bip(n, pairs, md, best, res)
	for (r = 1; r <= nstart; r++) {
		if (r == 1) cur = best
		else cur = nw_louvain_bip1(n, pairs, md, res, 1, J(0, 1, .))
		cq = nw_modularity_bip(n, pairs, md, cur, res)
		// repeat the search from the partition found, in random order, while it improves
		for (it = 1; it <= 20; it++) {
			nxt = nw_louvain_bip1(n, pairs, md, res, 1, cur)
			nq = nw_modularity_bip(n, pairs, md, nxt, res)
			if (nq > cq + 1e-12) {
				cq = nq
				cur = nxt
			}
			else break
		}
		if (cq > bq + 1e-12) {
			bq = cq
			best = cur
		}
	}
	return(best)
}

/* (sum of the percentages, number of row pairs) of the NODF of the rows of B */
real rowvector nw_nodf_part(real matrix B)
{
	real colvector k, kj, klo, si
	real matrix S
	real scalar n, s, e, i, tot, bs
	real colvector ok

	n = rows(B)
	if (n < 2) return((0, 1))
	k = rowsum(B)
	tot = 0
	bs = max((1, floor(4e6 / n)))
	for (s = 1; s <= n; s = s + bs) {
		e = min((n, s + bs - 1))
		S = B[|s, 1 \ e, .|] * B'
		for (i = s; i <= e; i++) {
			if (i == n) continue
			kj = k[|i + 1 \ n|]
			si = S[i - s + 1, (i + 1)..n]'
			klo = (kj :< k[i]) :* kj :+ (kj :> k[i]) :* k[i]
			ok = (kj :!= k[i]) :& (klo :> 0)
			if (sum(ok) > 0) tot = tot + sum(select(si, ok) :/ select(klo, ok))
		}
	}
	return((100 * tot, n * (n - 1) / 2))
}

/*
	Nestedness of a binary biadjacency matrix B (rows = one mode, columns = the other), after Almeida-Neto et al.
	(2008): for every pair of rows with different totals the percentage of the ones of the row with the smaller
	total that the other row shares (0 for equal totals), averaged over all pairs; the same for the columns; NODF
	pools both sets of pairs.  Equals vegan::nestednodf(web, order = TRUE) and the NODF2 of bipartite::nested.
	Returns (NODF, N.rows, N.columns).
*/
real rowvector nw_nodf(real matrix B)
{
	real rowvector r1, r2

	r1 = nw_nodf_part(B)
	r2 = nw_nodf_part(B')
	return(((r1[1] + r2[1]) / (r1[2] + r2[2]), r1[1] / r1[2], r2[1] / r2[2]))
}

/*
	Largest possible number of checkerboard units of two columns with a and b ones among n rows, constructed as in
	bipartite::C.score (the columns are laid out so that they overlap as little as the margins allow).
*/
real scalar nw_cmax(real scalar a, real scalar b, real scalar n)
{
	real colvector c1, c2, z
	real scalar half, rem, j

	if (a == 0 | b == 0 | a == n | b == n) return(0)
	half = floor(n / 2)
	c1 = J(n, 1, 0)
	c2 = J(n, 1, 0)
	if (a <= n / 2) c1[1::(2 * a)] = vec(J(1, a, 1) \ J(1, a, 0))
	else {
		c1[1::(2 * half)] = vec(J(1, half, 1) \ J(1, half, 0))
		rem = a - sum(c1)
		z = selectindex(c1 :== 0)
		c1[z[(rows(z) - rem + 1)::rows(z)]] = J(rem, 1, 1)
	}
	if (b <= n / 2) c2[1::(2 * b)] = vec(J(1, b, 0) \ J(1, b, 1))
	else {
		c2[1::(2 * half)] = vec(J(1, half, 0) \ J(1, half, 1))
		rem = b - sum(c2)
		z = selectindex(c2 :== 0)
		c2[z[(rows(z) - rem + 1)::rows(z)]] = J(rem, 1, 1)
	}
	j = sum(c1 :* c2)
	return((sum(c1) - j) * (sum(c2) - j))
}

/*
	C-score (Stone and Roberts 1990) of the columns of the binary matrix B, as in bipartite::C.score: for every
	pair of columns the number of checkerboard units (a - j)(b - j), a and b the column totals, j the rows in
	which both are 1; returns (mean over the pairs, mean over the pairs of the units divided by their maximum
	possible number, number of pairs used for the second mean).  A pair whose maximum is 0 (a column that is
	empty or full) has no normalised value and is left out of the second mean.
*/
real rowvector nw_cscore(real matrix B)
{
	real colvector k
	real matrix S
	real scalar n, c, s, e, i, j, bs, tot, totn, cnt, cntn, cm, d, key
	transmorphic scalar cache

	n = rows(B)
	c = cols(B)
	if (c < 2) return((., ., 0))
	k = colsum(B)'
	cache = asarray_create("real")
	tot = 0
	totn = 0
	cnt = 0
	cntn = 0
	bs = max((1, floor(4e6 / c)))
	for (s = 1; s <= c; s = s + bs) {
		e = min((c, s + bs - 1))
		S = B[., s..e]' * B
		for (i = s; i <= e; i++) {
			for (j = i + 1; j <= c; j++) {
				d = (k[i] - S[i - s + 1, j]) * (k[j] - S[i - s + 1, j])
				tot = tot + d
				cnt++
				key = min((k[i], k[j])) * (n + 2) + max((k[i], k[j]))
				if (asarray_contains(cache, key)) cm = asarray(cache, key)
				else {
					cm = nw_cmax(k[i], k[j], n)
					asarray(cache, key, cm)
				}
				if (cm > 0) {
					totn = totn + d / cm
					cntn++
				}
			}
		}
	}
	cm = .
	if (cntn > 0) cm = totn / cntn
	return((tot / cnt, cm, cntn))
}

/* maximum bipartite matching, native: the mode-2 partner (0 = none) of every node, mode-2 nodes 0 */
real colvector nwg_matching(real scalar n, real matrix el, real colvector modes)
{
	real rowvector aux
	real scalar st
	real matrix res

	res = nwg_comb(23, n, el, modes, J(1, 0, .), aux, st)
	if (st != 0) nwg_fail(st, "nwmatching")
	return(res[., 1])
}

real scalar nwg_scalar(string scalar nm)
{
	real matrix x

	x = st_numscalar(nm)
	return(length(x) == 1 ? x : .)
}

real matrix nwg_comb(real scalar alg, real scalar n, real matrix ties, real colvector nv,
		real rowvector par, real rowvector aux, real scalar status)
{
	string scalar origframe, argstr, vl
	real scalar nties, nr, nc, j
	real rowvector junk
	string rowvector vn
	real matrix res

	aux = J(1, 4, .)
	status = 2
	res = J(0, 0, .)
	nties = rows(ties)
	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_comb")
	stata("frame create __nwgraph_comb")
	st_framecurrent("__nwgraph_comb")
	st_addobs(max((n, nties, 1)))
	junk = st_addvar("double", ("v1", "v2", "v3", "v4"))
	if (nties > 0) {
		st_store((1::nties), ("v1", "v2"), ties[., (1, 2)])
		st_store((1::nties), "v3", (cols(ties) >= 3 ? ties[., 3] : J(nties, 1, 1)))
	}
	if (rows(nv) > 0) st_store((1::n), "v4", nv)

	argstr = strofreal(alg) + " " + strofreal(n) + " " + strofreal(nties)
	for (j = 1; j <= cols(par); j++) argstr = argstr + " " + strofreal(par[j], "%21.0g")
	st_numscalar("__nwg_status", .)
	st_numscalar("__nwg_rows", .)
	st_numscalar("__nwg_cols", .)
	for (j = 1; j <= 4; j++) st_numscalar("__nwg_a" + strofreal(j), .)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	if (_stata("plugin call nwgraph_native v1 v2 v3 v4, " + char(34) + argstr + char(34), 1) == 0) {
		status = nwg_scalar("__nwg_status")
		if (status == .) status = 2
		for (j = 1; j <= 4; j++) aux[j] = nwg_scalar("__nwg_a" + strofreal(j))
		nr = nwg_scalar("__nwg_rows")
		nc = nwg_scalar("__nwg_cols")
		if (status == 0 & nr != . & nr > 0 & nc > 0) {
			if (st_nobs() < nr) st_addobs(nr - st_nobs())
			vn = J(1, nc, "")
			vl = "v1 v2 v3 v4"
			for (j = 1; j <= nc; j++) {
				vn[j] = "v" + strofreal(4 + j)
				vl = vl + " " + vn[j]
			}
			junk = st_addvar("double", vn)
			if (_stata("plugin call nwgraph_native " + vl + ", " + char(34) + "99 0 0 " + strofreal(nc) + char(34), 1) == 0) {
				res = st_data((1::nr), vn)
			}
			else status = 2
		}
		else if (status == 0) res = J(0, (nc == . ? 0 : nc), .)
	}
	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_comb")
	return(res)
}

void nwg_fail(real scalar status, string scalar what)
{
	errprintf("{p 0 2 2}%s: the native kernel ran out of memory or failed (status %g).{p_end}\n", what, status)
	exit(error(3900))
}

/*
	Symmetric 0/1 tie list of an edgelist() result: one row (i,j) in each
	direction for every pair with a positive tie in either direction, no
	loops, sorted by i then j and without duplicates - the sparse form of
	get_matrix_mod(0,0) with the diagonal cleared.
*/
real matrix nwg_sym01(real matrix el)
{
	real matrix p

	if (rows(el) == 0) return(J(0, 2, 0))
	p = select(el, (el[., 3] :> 0) :& (el[., 3] :< .) :& (el[., 1] :!= el[., 2]))
	if (rows(p) == 0) return(J(0, 2, 0))
	return(uniqrows(p[., (1, 2)] \ p[., (2, 1)]))
}

/* cohesive blocks: nblocks x (n+1), column 1 the block's connectivity, then 0/1 membership */
real matrix nwg_cohesion(real scalar n, real matrix pairs)
{
	real rowvector aux
	real scalar st
	real matrix res
	real colvector out

	res = nwg_comb(3, n, pairs, J(0, 1, .), (0), aux, st)
	if (st != 0) nwg_fail(st, "nwcohesion")
	out = J(aux[1] * (n + 1), 1, 0)
	if (rows(res) > 0) {
		out[(res[., 1] :- 1) :* (n + 1) :+ 1] = res[., 3]
		out[(res[., 1] :- 1) :* (n + 1) :+ res[., 2] :+ 1] = J(rows(res), 1, 1)
	}
	return(colshape(out, n + 1))
}

/* n x n edge-connectivity matrix from the equivalent-flow tree the kernel returns */
real matrix nwg_lambda(real scalar n, real matrix pairs)
{
	real rowvector aux, v
	real scalar st, s, p, f
	real matrix res, lam

	lam = J(n, n, 0)
	if (n <= 1) return(lam)
	res = nwg_comb(5, n, pairs, J(0, 1, .), J(1, 0, .), aux, st)
	if (st != 0) nwg_fail(st, "nwlambda")
	for (s = 2; s <= n; s++) {
		p = res[s, 1]
		f = res[s, 2]
		v = lam[p, 1..(s-1)]
		v[p] = f
		v = (f :< v) :* f :+ (f :>= v) :* v
		lam[s, 1..(s-1)] = v
		lam[1..(s-1), s] = v'
	}
	return(lam)
}

/*
	Symmetrised tie weights as get_matrix_mod(val, 0) defines them, as a
	sparse (i, j, w) list with both directions and no loops: for an
	undirected network the stored weights (binarised when they are valued
	and val is 0); for a directed one max(w_ij, w_ji) with an absent tie
	counting 0 (or 0/1 when val is 0).
*/
real matrix nwg_symw(real matrix el, real scalar isdirect, real scalar isvalued, real scalar val)
{
	real matrix p, q
	real colvector key, first, cnt
	real scalar m

	if (rows(el) == 0) return(J(0, 3, 0))
	p = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0))
	if (rows(p) == 0) return(J(0, 3, 0))
	if (isdirect == 0) {
		if (val == 1 | isvalued == 0) return(p)
		p = select(p, p[., 3] :> 0)
		p[., 3] = J(rows(p), 1, 1)
		return(p)
	}
	if (val == 0) {
		q = nwg_sym01(el)
		return((q, J(rows(q), 1, 1)))
	}
	q = p \ (p[., 2], p[., 1], p[., 3])
	q = sort(q, (1, 2, -3))
	m = rows(q)
	key = q[., 1] :* (max(q[., (1, 2)]) + 1) :+ q[., 2]
	first = J(m, 1, 1)
	cnt = J(m, 1, 0)
	if (m > 1) {
		first[2::m] = (key[2::m] :!= key[1::(m-1)])
		/* cnt = 1 on the first row of a pair that is listed in both directions */
		cnt[1::(m-1)] = first[1::(m-1)] :* (key[2::m] :== key[1::(m-1)])
	}
	/* a pair listed in both directions keeps its larger weight; a pair listed once pairs with an absent tie (0) */
	q = select(q, first :& ((cnt :== 1) :| (q[., 3] :> 0)))
	return(q)
}

/*
	Factions on the sparse symmetrised weights: the starting partition (nodes
	sorted by weighted degree, dealt out to the groups round-robin) is built here
	with the same Mata sort() as Factions(), so ties among equal degrees are
	broken identically; the relocation sweeps run in the kernel with an
	incremental fitness (the correlation is rebuilt from the within-group tie
	weight and the number of same-group ordered pairs, O(degree + groups) per
	candidate instead of O(n^2)). Returns the n group labels and, in row n+1, the
	fitness (agrees with the dense computation to rounding, about 1e-15).
*/
real matrix nwg_factions(real scalar K, real scalar val, real scalar maxiter, real matrix el,
		real scalar n, real scalar isdirect, real scalar isvalued)
{
	real matrix sw, byDeg, info, res
	real colvector deg, groups
	real rowvector aux
	real scalar st

	sw = nwg_symw(el, isdirect, isvalued, val)
	if (rows(sw) == 0) {
		errprintf("{p 0 2 2}Factions detection requires at least one tie in the network.{p_end}\n")
		exit(error(6556))
	}
	if (max(sw[., 3]) <= 0) {
		errprintf("{p 0 2 2}Factions detection requires at least one tie in the network.{p_end}\n")
		exit(error(6556))
	}
	if (K < 2 | K > n) {
		errprintf("{p 0 2 2}Factions requires groups() to be between 2 and the number of nodes.{p_end}\n")
		exit(error(6556))
	}
	deg = J(n, 1, 0)
	info = panelsetup(sw[., 1], 1)
	deg[sw[info[., 1], 1]] = panelsum(sw[., 3], info)
	deg = deg :+ deg
	byDeg = sort(((1::n), deg), (-2,1))
	groups = J(n, 1, .)
	groups[byDeg[., 1]] = mod((1::n) :- 1, K) :+ 1
	res = nwg_comb(4, n, sw, groups, (K, maxiter), aux, st)
	if (st != 0) nwg_fail(st, "nwfactions")
	return(res \ aux[1])
}

/*
	nwinduced, measure(degree): induced(v) = (sum of the degrees) - (sum of the degrees of the network
	without v) = 2 * (stored ties of v) - 1 if v carries a self-tie. Matches the leave-one-out loop,
	which counts stored ties (nwdegree with alpha 0).
*/
real colvector nwg_induced_degree(real matrix el, real scalar n)
{
	real colvector k, ego, lp
	real matrix info

	k = J(n, 1, 0)
	lp = J(n, 1, 0)
	if (rows(el) > 0) {
		ego = sort(el[., 1], 1)
		info = panelsetup(ego, 1)
		k[ego[info[., 1]]] = info[., 2] - info[., 1] :+ 1
		ego = select(el[., 1], el[., 1] :== el[., 2])
		if (rows(ego) > 0) lp[ego] = J(rows(ego), 1, 1)
	}
	return(2 :* k - lp)
}

/* 4-node motif census (1 x 7): path, star, cycle, paw, diamond, k4, disconnected */
real rowvector nwg_motif4(real scalar n, real matrix pairs)
{
	real rowvector aux
	real scalar st
	real matrix res

	res = nwg_comb(6, n, pairs, J(0, 1, .), J(1, 0, .), aux, st)
	if (st != 0) nwg_fail(st, "nwmotifs")
	return(res)
}

/* Mata classes of the combinatorial searches: summary of the last enumeration */
void nwg_enum_opts(real scalar mc, real scalar co, real scalar mw)
{
	external real scalar nwg_maxcliques, nwg_countonly, nwg_maxwork

	mc = (nwg_maxcliques == . ? 100000 : nwg_maxcliques)
	co = (nwg_countonly == . ? 0 : nwg_countonly)
	mw = (nwg_maxwork == . ? 60 : nwg_maxwork)         // seconds of search
}

/* sets the summary of the last enumeration from a 0/1 set matrix when the kernel did not (Mata fallback) */
void nwg_enum_summary(real matrix M)
{
	external real scalar nwg_enum_count, nwg_enum_max
	external real matrix nwg_enum_hist, nwg_enum_nodevar
	real colvector sz, u
	real scalar i

	if (nwg_enum_count != .) {
		if (rows(nwg_enum_hist) == 0) nwg_enum_hist = J(1, 2, 0)
		return
	}
	nwg_enum_nodevar = (rows(M) > 0 ? editvalue(colmax(M :* rowsum(M))', 0, .) : J(cols(M), 1, .))
	nwg_enum_count = rows(M)
	if (rows(M) == 0) {
		nwg_enum_max = 0
		nwg_enum_hist = J(1, 2, 0)
		return
	}
	sz = rowsum(M)
	nwg_enum_max = max(sz)
	u = uniqrows(sz)
	nwg_enum_hist = (u, J(rows(u), 1, 0))
	for (i = 1; i <= rows(u); i++) nwg_enum_hist[i, 2] = sum(sz :== u[i])
}

void nwg_enum_reset(real scalar maxcliques, real scalar countonly, | real scalar maxwork, real scalar nomatrix)
{
	external real scalar nwg_maxcliques, nwg_countonly, nwg_maxwork, nwg_nomatrix, nwg_enum_count, nwg_enum_max
	external real matrix nwg_enum_hist, nwg_enum_nodevar

	nwg_maxcliques = maxcliques
	nwg_countonly = countonly
	nwg_maxwork = (args() >= 3 ? maxwork : .)
	nwg_nomatrix = (args() >= 4 ? nomatrix : .)
	nwg_enum_nodevar = J(0, 1, .)
	nwg_enum_count = .
	nwg_enum_max = .
	nwg_enum_hist = J(0, 2, .)
}

/* per-node largest size of a set containing the node (missing if none), from the (set, node) pairs of the kernel */
real colvector nwg_enum_nodemax(real matrix res, real scalar n)
{
	real colvector sz, nv, ord, first
	real matrix info
	real scalar m

	nv = J(n, 1, .)
	m = rows(res)
	if (m == 0) return(nv)
	info = panelsetup(res[., 1], 1)
	// [., 1]: with a single set the sizes are 1 x 1, and a vector subscript of a 1 x 1 matrix gives a ROW vector
	// (conformability error r(3200) below); a matrix subscript keeps the column
	sz = info[., 2] - info[., 1] :+ 1
	sz = sz[res[., 1], 1]
	ord = order((res[., 2], -sz), (1, 2))
	first = J(m, 1, 1)
	if (m > 1) first[2::m] = (res[ord[2::m], 2] :!= res[ord[1::(m-1)], 2])
	nv[res[select(ord, first), 2]] = sz[select(ord, first)]
	return(nv)
}

/*
	Runs an exhaustive search kernel (alg 8: n-cliques, n-clans; alg 9:
	k-plexes) and returns the maximal sets as a 0/1 matrix, one row per set,
	n columns, in the order the Mata routines produced them. With the
	countonly setting it returns an empty matrix and leaves the size
	histogram in nwg_enum_hist; the number of sets in nwg_enum_count and the
	largest size in nwg_enum_max in both modes.
*/
real matrix nwg_enum(string scalar what, real scalar alg, real scalar n, real matrix ties,
		real rowvector par, real rowvector extra, string scalar optname)
{
	external real scalar nwg_enum_count, nwg_enum_max, nwg_nomatrix
	external real matrix nwg_enum_hist, nwg_enum_nodevar
	real rowvector aux
	real scalar st, cells, maxcliques, countonly, maxwork
	real matrix res, out

	nwg_enum_opts(maxcliques, countonly, maxwork)
	res = nwg_comb(alg, n, ties, J(0, 1, .), (par, maxcliques, countonly, extra, maxwork), aux, st)
	if (st == 1) {
		if (what == "nwnclan") {
			errprintf("{p 0 2 2}%s: more than %g maximal n-cliques had to be examined while looking for n-clans; stopped.{p_end}\n", what, maxcliques)
			errprintf("{p 2 4 2}Raise the limit with option %s(#) (each examined n-clique costs a few microseconds), or lower n().{p_end}\n", optname)
		}
		else {
			errprintf("{p 0 2 2}%s: more than %g maximal sets (size >= minsize) found; stopped to protect memory.{p_end}\n", what, maxcliques)
			errprintf("{p 2 4 2}Raise the limit with option %s(#) (the result matrix needs sets x nodes numbers; option nomatrix skips it), or count only with option countonly.{p_end}\n", optname)
		}
		exit(error(484))
	}
	if (st == 3) {
		errprintf("{p 0 2 2}%s: the search was stopped after %g seconds without finishing (%g sets found so far).{p_end}\n", what, maxwork, aux[1])
		errprintf("{p 2 4 2}The number of maximal sets, and so the search time, grows exponentially with network size and density (and with k or n).{p_end}\n")
		errprintf("{p 2 4 2}Raise the limit with option maxtime(#) (seconds), or reduce n()/k() or the network.{p_end}\n")
		exit(error(484))
	}
	if (st != 0) nwg_fail(st, what)
	nwg_enum_count = aux[1]
	nwg_enum_max = aux[2]
	if (countonly) {
		nwg_enum_hist = (rows(res) > 0 ? res : J(1, 2, 0))
		return(J(0, n, 0))
	}
	if (nwg_nomatrix == 1) {
		nwg_enum_nodevar = nwg_enum_nodemax(res, n)
		return(J(0, n, 0))
	}
	cells = aux[1] * n
	if (cells > 5e7) {
		errprintf("{p 0 2 2}%s: the result matrix (%g sets x %g nodes = %g numbers, several copies of it are made) is too large to build.{p_end}\n", what, aux[1], n, cells)
		errprintf("{p 2 4 2}Use option nomatrix (per-node variable and counts only) or countonly.{p_end}\n")
		exit(error(484))
	}
	out = J(aux[1] * n, 1, 0)
	if (rows(res) > 0) out[(res[., 1] :- 1) :* n :+ res[., 2]] = J(rows(res), 1, 1)
	return(colshape(out, n))
}

					/* End utilities		*/
/* -------------------------------------------------------------------- */


mata:
/* -------------------------------------------------------------------- */
/* 
	Version 1 gobal object
		nwsdef is definition of networks
		nwsder is derived from nws
		
		datasync:  allows switching off -_nwdatasync- for speed-up
*/

class `NWs' {
	class `NWsdef' scalar nws
	class `NWsder' scalar nwsder
	
}


/* -------------------------------------------------------------------- */
/* -------------------------------------------------------------------- */
/* 
	Version 1 definition of a network
		name:		the name of the network
		label:		the label of the network
		nodenames:	name of nodes
		modes:		mode of nodes
		edge:		edge matrix
		isdirect:	if is direct graph
		is2mode:	if network is two-mode

	`modes' (a per-node "1"/"2" string rowvector, get/set via
	get_modes()/set_modes()) IS handled - populated by nwset's own
	bipartite ingestion paths, queried via get_nodes_mode1()/
	get_nodes_mode2()/is_2mode_boolean(), and (as of the nwsave/nwuse
	persistence fix below) round-tripped through save/reload via
	get_modes_labeled_string()/set_modes_from_labeled_string() - the
	stale "TODO: modes is not handled yet" note this comment used to
	carry here predates that persistence fix and was itself already
	inaccurate before it (modes was already read/written throughout
	the class), left uncorrected until now.

	`nodesmode1'/`nodesmode2' (below) are themselves NOT reliable
	sources of truth despite their names - get_nodes_mode1()/
	get_nodes_mode2() recompute their answer directly from `modes'
	every call and never read these two fields at all; only
	set_nodes_mode1() ever writes them, and grep confirms nothing reads
	them afterward. Left in place as genuinely dead/redundant fields
	rather than removed, consistent with this package's general
	preference for the smallest safe change over a speculative cleanup
	unrelated to whatever fix is actually in progress - noted here so a
	future reader does not mistake them for the authoritative store.
*/
/*
	Rarely used members of a network (labels, descriptions, temporal data), kept in one struct that every nw_def instance points to (member `ext').
	Every interactive Mata statement that touches a non-builtin symbol costs time proportional to the number of declared members of
	nw_def times the number of stored networks; the members here count as one.
*/
struct nw_defx {
	string scalar 		label
	string scalar		caption
	string scalar 		twomodedescription
	real scalar         nodesmode1
	real scalar         nodesmode2
	real colvector		match // holds information about case numbers to which nodes 1,2,3... match
	string scalar 		description_mode1
	string scalar 		description_mode2
	string scalar 		provenance // human-readable origin note, e.g. how a projected network was derived - see set_provenance()/get_provenance()
	real scalar			istemporal
	string scalar		temporaltype
	string scalar		timevar
	string scalar		startvar
	string scalar		endvar
	string scalar		eventtimevar
	real matrix			edgetime
	real matrix			edgestart
	real matrix			edgeend
	real scalar			timesparse
	real matrix			eventlist
	real scalar 		edgetype
}

class `NWdef' {
	pointer(struct nw_defx scalar) scalar ext // the rarely used members, see struct nw_defx
	string scalar 		name
	string rowvector 	nodes
	string rowvector	nodesvar
	string rowvector 	modes

	// Temporal metadata (two-mode/temporal architecture initiative, Part
	// II) - groundwork only, per the user's own explicit scope limit: no
	// full temporal-network modelling subsystem. Three semantics
	// distinguished by `temporaltype': "snapshot" (one timepoint per
	// tie, `edgetime' parallels `edge'), "interval" (start<=t<end per
	// tie, `edgestart'/`edgeend' parallel `edge'), "event" (timestamped
	// relational events, NOT persistent ties - stored separately in
	// `eventlist' as sender/receiver/eventtime/value rows (value 1 when
	// the event data have no value variable), never folded
	// into `edge' at all, so no static command can accidentally treat
	// an event stream as an ordinary graph without an explicit,
	// separate aggregation step). `timevar'/`startvar'/`endvar'/
	// `eventtimevar' are purely descriptive (the original Stata
	// variable name(s) time was declared from), mirroring how
	// `description_mode1'/`description_mode2' work for two-mode.

	real matrix 		edge
	`BOOL'				isdirect
	`BOOL'				isvalued
	`BOOL'		 		is2mode
	`BOOL'				isselfloop
              
	

/* -------------------------------------------------------------------- */
	/*
		Sparse index (CSR out-neighbors, CSC-style in-neighbors for directed
		networks). Derived from `edge`; rebuilt lazily on first access after
		any structural change. Additive only as of introduction: `edge`
		remains the authoritative source of truth and every existing method
		is unaffected. See build_sparse_index()/ensure_sparse_built().

		Invalidated by every NWdef method that writes `edge` directly. NOT
		invalidated by external mutation through the pointer returned by
		get_matrix() (e.g. nwreplace.ado writes through it) - callers that
		mix raw get_matrix() writes with the new sparse accessors on the
		same object must not assume the cache reflects such writes.
	*/
	real colvector		rowptr		// length nodes+1; out-CSR row pointers
	real colvector		colidx		// length nnz; target node per entry
	real colvector		cweight		// length nnz; tie weight per entry
	real colvector		rowptr_in	// length nodes+1; in-CSC (directed only)
	real colvector		colidx_in	// length nnz; source node per entry
	real colvector		edgeid_in	// length nnz; index into colidx/cweight
	`BOOL'				sparse_built

	/*
		Whether `edge' currently holds valid dense data. Missing (the
		default for every network built through the traditional dense
		path - create()/create_by_name()/set_edge()/init_edge() never
		touch this field) or `True' both mean "yes, `edge' is valid, use
		it directly" (see ensure_dense_built(): only an explicit `False'
		triggers on-demand materialization). Only set_edge_from_triplets()
		- a genuinely sparse-native construction path that never allocates
		an N x N matrix - sets this to `False'. See ensure_dense_built().
	*/
	`BOOL'				edge_dense_built

	/*
		1 while the in-neighbor index (rowptr_in, colidx_in, edgeid_in) of a directed network built by
		set_edge_from_triplets() has not been built yet: it needs a sort of all ties (5 s at 11 million ties)
		and is built by ensure_reverse_built() on the first call that reads it. Missing or 0: the index
		is valid (every other route builds it at once).
	*/
	real scalar			rev_pending
/* -------------------------------------------------------------------- */

//!! methods:

	void make_ext()
	void symmetrize()
	void create()
	void create_by_name()
	void create_by_name_sparse()
	void init_edge()
	void init_edge_sparse()

	string scalar get_name()
	real scalar get_nodes()
	string matrix get_nodenames()
	string scalar get_nodenames_string()
	string matrix get_nodesvar()
	string scalar get_nodesvar_string()
	real scalar get_nodeid_from_nodename()

	string matrix get_edgelist()
	string matrix get_edgelist_sparse()
	void edgelist_full_to_vars()
	void value_counts_to_vars()
	real scalar recode_weights()
	real scalar edgelist_sparse_ok()
	real scalar edgelist_sparse_ok_cross()
	string scalar get_isolate_source_string()
	string matrix get_edgelist_compressed()
	real matrix get_outdegree()
	real matrix get_indegree()
	string matrix get_modes()
	
	pointer(real matrix) get_matrix()
	pointer(real matrix) get_matrix_mod()
	pointer(real matrix) get_matrix_unvalued()
	real matrix get_matrix_copy()
	real matrix get_matrix_unvalued_copy()
	real matrix get_adjlist()
	real matrix get_path()

	void build_sparse_index()
	void build_reverse_index()
	void ensure_sparse_built()
	void ensure_reverse_built()
	void invalidate_sparse()
	void set_edge_from_triplets()
	void ensure_dense_built()
	real scalar is_dense_built()
	real colvector csr_rows()
	void symmetrize_sparse()
	real matrix neighbors()
	real matrix neighbors_in()
	real scalar degree()
	real scalar degree_in()
	real scalar has_edge()
	real scalar edge_weight()
	real matrix edgelist()
	real scalar check_issymmetric()
	real matrix calculate_burt()
	real rowvector edge_weight_row()
	real matrix calculate_constraint_dyadic()
	real matrix calculate_constraint_triplets()
	real scalar dyadstate()
	real matrix connected_neighbors()
	real matrix calculate_assortativity_pairs()

	string scalar is_selfloop()
	string scalar is_valued()
	string scalar is_directed()
	string scalar is_2mode()
	real scalar is_selfloop_boolean()
	real scalar is_valued_boolean()
	real scalar is_directed_boolean()
	real scalar is_2mode_boolean()
	real scalar has_node()
	string scalar get_label()
	string scalar get_caption()
	string scalar get_vars()
	real scalar get_maximum()
	real scalar get_minimum()
	real scalar get_missing_edges()
	real scalar get_edges_count()
	real scalar get_edges_sum()
	real scalar get_arcs_count()
	real scalar get_arcs_sum()
	real scalar get_density()
	real scalar get_selfloops_number()
    real scalar get_nodes_mode1()
    real scalar get_nodes_mode2() 
	string scalar get_description_mode1()
	string scalar get_description_mode2()
	string scalar get_provenance()
	real scalar is_temporal_boolean()
	string scalar is_temporal()
	string scalar get_temporal_type()
	string scalar get_timevar()
	string scalar get_startvar()
	string scalar get_endvar()
	string scalar get_eventtimevar()
	pointer(real matrix) get_edge_time()
	real scalar get_time_sparse()
	void set_time_sparse()
	pointer(real matrix) get_edge_start()
	pointer(real matrix) get_edge_end()
	pointer(real matrix) get_eventlist()

    real scalar check_valued()
    real scalar check_symmetry()
	
	real matrix single_source_dijkstra()
	real matrix calculate_shortestpaths_dijkstra()
    real matrix calculate_dyadcensus()
	real matrix calculate_triadcensus()
	real matrix calculate_distances()
	real matrix calculate_distances_bfs()
	real matrix calculate_distances_bfs_native()
	real matrix calculate_distances_dijkstra()
	real matrix calculate_distances_without()
	real matrix calculate_bridges_global()
	real matrix bridge_list()
	real matrix bridges_global_triplets()
	real scalar calculate_distance_pair()
	real scalar bfs_dist_excluding()
	real matrix bfs_hopdist_from()
	real matrix calculate_betweenness()
	real matrix calculate_betweenness_native()
	real matrix calculate_betweenness_weighted()
	real matrix calculate_components()
	real matrix calculate_lgc()
	real matrix calculate_clustering()
	real matrix calculate_balance()
	real scalar calculate_modularity()
	real scalar calculate_modularity_bipartite()
	real matrix detect_communities_bipartite()
	real scalar count_samemode_ties()
	void permute_swap()
	real matrix detect_communities_louvain()
	real matrix detect_communities_labelprop()
	real matrix calculate_concor()
	real matrix calculate_coreperiphery()
	real matrix calculate_factions()
	real matrix calculate_maxflow()
	real matrix calculate_bipartite_matching()
	real matrix calculate_matching_maxweight()
	real matrix get_path_weighted()
	real matrix calculate_pagerank()
	real matrix calculate_randomwalk_hitting()
	real matrix calculate_motif4()
	real matrix calculate_brokerage()
	real matrix calculate_2mode_degree()
	real matrix calculate_egostats()
	real matrix calculate_cliques()
	real matrix calculate_cliques_filtered()
	real matrix calculate_kplex()
	real matrix calculate_kplex_filtered()
	real matrix calculate_nclique()
	real matrix calculate_nclique_filtered()
	real matrix calculate_nclan_filtered()
	real matrix calculate_kcomponents()
	real matrix calculate_cohesion_hierarchy()
	real matrix calculate_laplacian()
	real matrix calculate_kcore()
	real matrix calculate_lambda()
	real matrix calculate_alterstat()
	real matrix calculate_alterstat_hop()
	real matrix calculate_similarity_index()
	real matrix correlate_nodes()
	
	void set()
	void set_name()
	void set_nodenames()
	void set_nodesvar()
	void set_nodes_from_string()
	real scalar cell_value()
	void set_edge_take()
	void set_edge()
	void set_label()
	void set_caption()
	void set_nodes()
	void set_selfloop()
	void set_directed()
	void set_valued()
	void set_2mode()
	void set_modes()
	void set_nodes_mode1()
	void set_nodes_mode2()
	void set_description_mode1()
	void set_description_mode2()
	void set_provenance()
	void set_temporal()
	void set_temporal_type()
	void set_timevar()
	void set_startvar()
	void set_endvar()
	void set_eventtimevar()
	void set_edge_time()
	void set_edge_interval()
	void set_eventlist()
	string scalar get_modes_labeled_string()
	void set_modes_from_labeled_string()

	void connect_edge()
	void add_node()
	void add_missing_nodes_from_string()
	void zap()
	void dumper()
	void update_nodesvar()
	void update_match()
	void data_sync()
	void keep_nodes()
	void drop_nodes()
	pointer(class `NWdef' scalar) scalar extract_subgraph()
	void copy_subgraph_into()
	void permute()
	void clean_matrix_2mode()
	`BOOL' rename_nodename()
	
	//void export_gexf()
}

/*
	Basic temporal graph-view slicing (two-mode/temporal architecture
	initiative, Part II): given a temporal network and a timepoint,
	return the (i,j,weight) triplets of ties active at that instant -
	the conceptual model requested is "temporal network -> select edges
	active at t -> static graph view -> ordinary nw algorithm", so
	these deliberately return the SAME triplet shape
	set_edge_from_triplets() already consumes elsewhere (nw2project),
	not a new representation. Documented interval convention:
	start <= t < end; a missing end (edgeend == .) is treated as
	open-ended (Mata's missing-as-+infinity comparison semantics
	already make `ee[i,j] > at' true whenever ee[i,j] is missing, so no
	special-casing is needed) - a missing START is NOT specially
	handled (would need the opposite convention, missing-as-negative-
	infinity, which Mata does not give for free) and is simply excluded,
	a documented simplification, not silently wrong.
*/
real matrix nwattime_slice_snapshot(pointer(class nw_def scalar) scalar p, real scalar at){
	real matrix et
	et = *(p->get_edge_time())
	if (!p->get_time_sparse()) return(nwattime_slice_dense(p, et, et, at, 0))
	// the pairs observed at exactly this time
	if (rows(et) == 0) return(J(0,3,0))
	if (cols(et) > 3) return(nwattime_ties_of_rows(select(et[., (1, 2, 4)], (et[., 3] :!= .) :& (et[., 3] :== at))))
	return(nwattime_ties_of_pairs(p, select(et[., (1, 2)], (et[., 3] :!= .) :& (et[., 3] :== at))))
}

real matrix nwattime_slice_interval(pointer(class nw_def scalar) scalar p, real scalar at){
	real matrix es, ee
	es = *(p->get_edge_start())
	ee = *(p->get_edge_end())
	if (!p->get_time_sparse()) return(nwattime_slice_dense(p, es, ee, at, 1))
	// the pairs with an interval that contains the time: start <= t < end; a missing end is open-ended (missing is
	// larger than every number in Mata), a missing start is excluded
	if (rows(es) == 0) return(J(0,3,0))
	// of several such intervals of a pair the one that starts last counts (the list is sorted by ego, alter, start)
	if (cols(es) > 3) return(nwattime_ties_of_rows(select(es[., (1, 2, 4)], (es[., 3] :!= .) :& (es[., 3] :<= at) :& (ee[., 3] :> at))))
	return(nwattime_ties_of_pairs(p, select(es[., (1, 2)], (es[., 3] :!= .) :& (es[., 3] :<= at) :& (ee[., 3] :> at))))
}

/* the ties (i, j, value) of rows sorted by i, j: the last row of a pair, without loops and zero or missing values */
real matrix nwattime_ties_of_rows(real matrix R)
{
	real matrix out
	real scalar m

	m = rows(R)
	if (m == 0) return(J(0,3,0))
	if (m > 1) R = select(R, (R[|1, 1 \ m - 1, 1|] :!= R[|2, 1 \ m, 1|]) :| (R[|1, 2 \ m - 1, 2|] :!= R[|2, 2 \ m, 2|]) \ 1)
	out = select(R, (R[., 1] :!= R[., 2]) :& (R[., 3] :< .) :& (R[., 3] :!= 0))
	return(rows(out) == 0 ? J(0,3,0) : out)
}

/* the stored ties (i, j, value) of the pairs in P (rows i, j; repeats allowed), in row-major order, without loops and zero or missing values */
real matrix nwattime_ties_of_pairs(pointer(class nw_def scalar) scalar p, real matrix P)
{
	real matrix el, out
	real colvector w
	if (rows(P) == 0) return(J(0,3,0))
	P = uniqrows(P)
	P = select(P, P[., 1] :!= P[., 2])
	if (rows(P) == 0) return(J(0,3,0))
	el = p->edgelist()
	if (rows(el) == 0) return(J(0,3,0))
	// the value of the stored tie of every pair (el is sorted by ego, alter)
	w = nw_triplet_values(el, p->get_nodes(), P)
	out = select((P, w), (w :!= .) :& (w :!= 0))
	return(rows(out) == 0 ? J(0,3,0) : out)
}

/* networks declared by an older version, whose times are n x n matrices (one time per pair) */
real matrix nwattime_slice_dense(pointer(class nw_def scalar) scalar p, real matrix es, real matrix ee, real scalar at, real scalar interval){
	real matrix el, out
	real scalar k, nout, i, j, w, on
	el = p->edgelist()
	out = J(rows(el), 3, 0)
	nout = 0
	for (k=1; k<=rows(el); k++){
		i = el[k,1]; j = el[k,2]; w = el[k,3]
		if (interval) on = (es[i,j] != . & es[i,j] <= at & ee[i,j] > at)
		else on = (es[i,j] != . & es[i,j] == at)
		if (i != j & on & w != . & w != 0){
			nout = nout + 1
			out[nout,1] = i
			out[nout,2] = j
			out[nout,3] = w
		}
	}
	if (nout == 0) return(J(0,3,0))
	return(out[(1::nout),.])
}

/*
	Event slicing is a plain exact-timestamp match (no windowing/
	aggregation - explicitly out of scope for this pass, see
	docs/ROADMAP.md), producing a binary tie per matching event. This
	is the ONE place an event network is allowed to become a persistent
	graph, and only because the user explicitly requested exactly this
	instant via at() - matching the specification's own "acceptable for
	static commands to reject event networks without explicit window"
	language: this command IS the explicit request.
*/
real matrix nwattime_slice_event(pointer(class nw_def scalar) scalar p, real scalar at){
	real matrix ev, out
	real colvector key, ks, first
	real scalar nev, n, nk
	ev = *(p->get_eventlist())
	nev = rows(ev)
	n = p->get_nodes()
	// two+ events between the same pair at the exact same t would emit duplicate triplet rows, which
	// set_edge_from_triplets() (the consumer) does not dedupe itself: one tie per distinct pair, in row-major order
	if (nev == 0) return(J(0,3,0))
	ev = select(ev, (ev[.,3] :!= .) :& (ev[.,3] :== at) :& (ev[.,1] :> 0) :& (ev[.,2] :> 0) :& (ev[.,1] :!= ev[.,2]))
	if (rows(ev) == 0) return(J(0,3,0))
	key = ev[.,1] :* (n + 1) :+ ev[.,2]
	ks = uniqrows(key)
	out = J(rows(ks), 3, 1)
	out[.,1] = floor(ks :/ (n + 1))
	out[.,2] = ks :- out[.,1] :* (n + 1)
	return(out)
}

/*
	Window slicing: the static view of a temporal network over the window [from, to). Every observation of a tie
	(an event, a wave of a snapshot network, an interval of an interval network) that falls in the window is one row
	(ego, alter, start, end, value); then the rows of a pair become one tie by agg: 1 binary, 2 count (number of
	observations), 3 first (value of the earliest), 4 last (value of the latest). Windows: event and snapshot rows
	count when from <= time < to; interval rows count when they overlap the window (rule 1 = any: start < to and
	end > from) or cover it (rule 2 = all: start <= from and end >= to); a missing end is open-ended. Returns the
	triplets of the tie list (an undirected tie in both directions); nobs is the number of observations in the window.
*/
/* rows (i, j, time, value) of the stored ties el for networks whose times are an n x n matrix M */
real matrix nwattime_dense_rows(real matrix M, real matrix el)
{
	real matrix out
	real scalar k
	out = J(rows(el), 4, 0)
	for (k = 1; k <= rows(el); k++) out[k, .] = (el[k, 1], el[k, 2], M[el[k, 1], el[k, 2]], el[k, 3])
	return(out)
}

real matrix nwattime_window(pointer(class nw_def scalar) scalar p, string scalar ttype, real scalar from, real scalar to, real scalar agg, real scalar rule, real scalar directed, real scalar nobs)
{
	real matrix R, es, ee, et, el, out
	real colvector w, key, o, s, f, l, cnt, v, ks
	real scalar n, m, k

	n = p->get_nodes()
	R = J(0, 5, 0)
	if (ttype == "event") {
		et = *(p->get_eventlist())
		if (rows(et) > 0) {
			et = select(et, (et[., 3] :!= .) :& (et[., 3] :>= from) :& (et[., 3] :< to) :& (et[., 1] :> 0) :& (et[., 2] :> 0))
			if (rows(et) > 0) R = (et[., 1], et[., 2], et[., 3], et[., 3], et[., 4])
		}
	}
	else if (ttype == "snapshot") {
		et = *(p->get_edge_time())
		if (!p->get_time_sparse()) {
			el = p->edgelist()
			if (rows(el) > 0) {
				et = nwattime_dense_rows(et, el)
			}
			else et = J(0, 4, 0)
		}
		if (rows(et) > 0) {
			et = select(et, (et[., 3] :!= .) :& (et[., 3] :>= from) :& (et[., 3] :< to))
			if (rows(et) > 0) {
				if (cols(et) > 3) R = (et[., 1], et[., 2], et[., 3], et[., 3], et[., 4])
				else {
					el = p->edgelist()
					w = nw_triplet_values(el, n, et[., (1, 2)])
					R = (et[., 1], et[., 2], et[., 3], et[., 3], w)
				}
			}
		}
	}
	else {
		es = *(p->get_edge_start())
		ee = *(p->get_edge_end())
		if (!p->get_time_sparse()) {
			el = p->edgelist()
			if (rows(el) > 0) {
				es = nwattime_dense_rows(es, el)
				ee = nwattime_dense_rows(ee, el)
			}
			else {
				es = J(0, 4, 0)
				ee = es
			}
		}
		if (rows(es) > 0) {
			if (rule == 1) f = (es[., 3] :!= .) :& (es[., 3] :< to) :& (ee[., 3] :> from)
			else f = (es[., 3] :!= .) :& (es[., 3] :<= from) :& (ee[., 3] :>= to)
			if (any(f)) {
				es = select(es, f)
				ee = select(ee, f)
				if (cols(es) > 3) R = (es[., 1], es[., 2], es[., 3], ee[., 3], es[., 4])
				else {
					el = p->edgelist()
					w = nw_triplet_values(el, n, es[., (1, 2)])
					R = (es[., 1], es[., 2], es[., 3], ee[., 3], w)
				}
			}
		}
	}
	// no loops; an undirected tie is one pair (smaller node first); the two directions that nwset stored for a
	// snapshot or interval observation are one observation, the repeated events of a pair are not
	if (rows(R) > 0) R = select(R, R[., 1] :!= R[., 2])
	if (rows(R) > 0 & !directed) {
		R = (rowmin(R[., 1..2]), rowmax(R[., 1..2]), R[., 3..5])
		if (ttype != "event") R = uniqrows(R)
	}
	nobs = rows(R)
	if (nobs == 0) return(J(0, 3, 0))
	// by pair, then by time (start, end); stable for equal rows
	o = order((R, (1::rows(R))), (1, 2, 3, 4, 6))
	R = R[o, .]
	m = rows(R)
	key = R[., 1] :* (n + 1) :+ R[., 2]
	if (m > 1) {
		f = (1 \ (key[|2 \ m|] :!= key[|1 \ m - 1|]))
		l = (key[|1 \ m - 1|] :!= key[|2 \ m|]) \ 1
	}
	else {
		f = 1
		l = 1
	}
	s = nw_which(f)
	k = rows(s)
	cnt = nw_which(l) :- s :+ 1
	if (agg == 1) v = J(k, 1, 1)
	else if (agg == 2) v = cnt
	else if (agg == 3) v = R[s, 5]
	else v = R[nw_which(l), 5]
	out = (R[s, 1], R[s, 2], v)
	out = select(out, (out[., 3] :< .) :& (out[., 3] :!= 0))
	if (rows(out) == 0) return(J(0, 3, 0))
	if (!directed) out = out \ (out[., 2], out[., 1], out[., 3])
	o = order(out, (1, 2))
	return(out[o, .])
}

/*
	Store the times of the ties of p: for a snapshot network (interval = 0) the list (ego, alter, time), for an
	interval network the list (ego, alter, start) as edgestart and the matching list (ego, alter, end) as edgeend,
	row by row. Every observation of a pair is kept (build_edge_time_list()), so a tie can come and go. The lists
	are always used (timesparse = 1); the n x n matrices of older versions held one time per pair only.
*/
void nw_set_temporal_values(pointer(class nw_def scalar) scalar p, string colvector lab1, string colvector lab2, real colvector v1, real colvector v2, real scalar symmetric, real scalar interval, | real colvector val)
{
	real matrix L
	real colvector v

	v = J(0, 1, .)
	if (args() > 7) v = val
	p->set_time_sparse(1)
	if (!interval) {
		p->set_edge_time(build_edge_time_list(p->get_nodenames(), lab1, lab2, v1, J(0, 1, .), symmetric, v))
	}
	else {
		L = build_edge_time_list(p->get_nodenames(), lab1, lab2, v1, v2, symmetric, v)
		// with values both lists carry them in a fourth column
		if (cols(L) == 5) p->set_edge_interval(L[., (1, 2, 3, 5)], L[., (1, 2, 4, 5)])
		else p->set_edge_interval(L[., (1, 2, 3)], L[., (1, 2, 4)])
	}
}

/*
	Large networks: operations on a network that is held as stored ties only (is_dense_built() false) work on
	the tie list; a network with a dense matrix, and every two-mode network, keeps the dense route.
*/
real scalar nw_ties_only(pointer(class nw_def scalar) scalar p)
{
	return(!p->is_dense_built() & p->is_2mode_boolean() != 1)
}

/*
	"label=mode" pairs (comma separated) of the nodes of a two-mode network that have no tie, for the edge list
	characteristic _dta[nwtoedge_modes] (an isolated node does not appear in a list of ties, so its mode would be
	lost); "" when the string would not fit a Stata characteristic.
*/
string scalar nw_isolate_modes_string(pointer(class nw_def scalar) scalar p)
{
	real matrix el
	real colvector has, iso
	string rowvector nm, md
	string scalar res

	el = p->edgelist()
	has = J(p->get_nodes(), 1, 0)
	if (rows(el) > 0) has[el[., 1]] = J(rows(el), 1, 1)
	iso = selectindex(has :== 0)
	if (rows(iso) == 0) return("")
	nm = p->get_nodenames()
	md = p->get_modes()
	res = invtokens(nm[1, iso'] :+ "=" :+ md[1, iso'], ",")
	if (strlen(res) > 60000) return("")
	return(res)
}

/* dst := transpose of src (dst is a copy of src, or src itself) */
void nw_transpose_net(pointer(class nw_def scalar) scalar src, pointer(class nw_def scalar) scalar dst)
{
	real matrix el
	real scalar wasvalued

	if (!nw_ties_only(src)) {
		dst->set_edge((*src->get_matrix())')
		return
	}
	el = src->edgelist()
	wasvalued = dst->is_valued_boolean()
	dst->set_edge_from_triplets(el[., 2], el[., 1], el[., 3], dst->is_directed_boolean())
	dst->set_valued(wasvalued)
}

/*
	Counts of ties kept, formed and dissolved between two networks of the same nodes, per node (n x 3: in both,
	only in the second, only in the first), ties being the cells above 0 outside the diagonal (a tie is kept in
	both directions of an undirected network, as in the dense route).  For networks held as stored ties the
	counts come from the tie lists (sort and compare keys); otherwise from the two n x n matrices.
*/
real matrix nw_turnover_counts(pointer(class nw_def scalar) scalar p1, pointer(class nw_def scalar) scalar p2, real scalar isdirected)
{
	real matrix el1, el2, A1, A2, out
	real colvector k1, k2, k, o, ks, e, src, first, inb, cnt
	real scalar n, m

	n = p1->get_nodes()
	out = J(n, 3, 0)
	if (!nw_ties_only(p1) | !nw_ties_only(p2)) {
		// missing ties are no ties
		A1 = editmissing(*p1->get_matrix_mod(0, isdirected), 0) :!= 0
		A2 = editmissing(*p2->get_matrix_mod(0, isdirected), 0) :!= 0
		_diag(A1, 0)
		_diag(A2, 0)
		out[., 1] = rowsum(A1 :& A2)
		out[., 2] = rowsum(A2 :& !A1)
		out[., 3] = rowsum(A1 :& !A2)
		return(out)
	}
	el1 = p1->edgelist()
	el2 = p2->edgelist()
	el1 = select(el1, (el1[., 3] :> 0) :& (el1[., 3] :< .) :& (el1[., 1] :!= el1[., 2]))
	el2 = select(el2, (el2[., 3] :> 0) :& (el2[., 3] :< .) :& (el2[., 1] :!= el2[., 2]))
	k1 = el1[., 1] :* (n + 1) :+ el1[., 2]
	k2 = el2[., 1] :* (n + 1) :+ el2[., 2]
	k = k1 \ k2
	m = rows(k)
	if (m == 0) return(out)
	e = el1[., 1] \ el2[., 1]
	src = J(rows(k1), 1, 1) \ J(rows(k2), 1, 2)
	o = order(k, 1)
	ks = k[o]
	e = e[o]
	src = src[o]
	if (m > 1) {
		first = (ks[|1 \ m - 1|] :== ks[|2 \ m|]) \ 0        // first of a pair of equal keys: the tie is in both
		inb = first :| (0 \ first[|1 \ m - 1|])
	}
	else {
		first = 0
		inb = 0
	}
	out[., 1] = nw_count_by(e[selectindex(first)], n)
	out[., 2] = nw_count_by(e[selectindex(!inb :& src :== 2)], n)
	out[., 3] = nw_count_by(e[selectindex(!inb :& src :== 1)], n)
	return(out)
}

/* how often each of 1..n occurs in v */
real colvector nw_count_by(real colvector v, real scalar n)
{
	real colvector cnt, sv
	real matrix info

	cnt = J(n, 1, 0)
	if (rows(v) == 0) return(cnt)
	sv = sort(v, 1)
	info = panelsetup(sv, 1)
	cnt[sv[info[., 1]]] = info[., 2] :- info[., 1] :+ 1
	return(cnt)
}

/*
	The number of two-step paths i -> k -> j for every tie (i,j) of the list el (rows ego, alter, x; no loops, each
	pair once): the rows (i, j, count) of the ties with at least one path.  Every path is listed once (sum over k
	of the in-degree times the out-degree of k) and the paths are counted on the tie keys by sorting.
*/
real matrix nw_shared_core(real scalar n, real matrix el)
{
	real colvector oo, oi, optr, iptr, outdeg, indeg, dst_o, in_src, pk, kk, ks, tk, allk, flag, cnt, ak, ac, o, u, v, keep, first
	real colvector A, B
	real scalar m, k, tot, pos, nu, ma
	real matrix info

	m = rows(el)
	if (m == 0) return(J(0, 3, 0))
	outdeg = nw_count_by(el[., 1], n)
	indeg = nw_count_by(el[., 2], n)
	tot = sum(indeg :* outdeg)
	if (tot == 0) return(J(0, 3, 0))
	oo = order((el[., 1], el[., 2]), (1, 2))
	dst_o = el[oo, 2]
	oi = order((el[., 2], el[., 1]), (1, 2))
	in_src = el[oi, 1]
	optr = 1 \ (1 :+ runningsum(outdeg))
	iptr = 1 \ (1 :+ runningsum(indeg))
	pk = J(tot, 1, .)
	pos = 0
	for (k = 1; k <= n; k++) {
		if (indeg[k] == 0 | outdeg[k] == 0) continue
		A = in_src[|iptr[k] \ iptr[k + 1] - 1|]
		B = dst_o[|optr[k] \ optr[k + 1] - 1|]
		kk = vec(J(1, rows(B), A :* (n + 1)) :+ J(rows(A), 1, B'))
		pk[|pos + 1 \ pos + rows(kk)|] = kk
		pos = pos + rows(kk)
	}
	ks = sort(pk, 1)
	info = panelsetup(ks, 1)
	nu = rows(info)
	ak = ks[info[., 1]]
	ac = info[., 2] :- info[., 1] :+ 1
	tk = el[., 1] :* (n + 1) :+ el[., 2]
	allk = ak \ tk
	flag = J(nu, 1, 1) \ J(rows(tk), 1, 2)
	cnt = ac \ J(rows(tk), 1, 0)
	o = order((allk, flag), (1, 2))
	allk = allk[o]
	flag = flag[o]
	cnt = cnt[o]
	ma = rows(allk)
	if (ma < 2) return(J(0, 3, 0))
	first = (allk[|1 \ ma - 1|] :== allk[|2 \ ma|]) :& (flag[|1 \ ma - 1|] :== 1)
	keep = selectindex(first)
	if (rows(keep) == 0) return(J(0, 3, 0))
	ks = allk[keep]
	u = floor(ks :/ (n + 1))
	v = ks :- u :* (n + 1)
	return((u, v, cnt[keep]))
}

/*
	nwshared: the network whose value on a tie (i,j) is the number of nodes k with i -> k -> j (the dense route is
	M :* (M * M) for the 0/1 tie matrix M); ties without a path get the value 0, i.e. no tie.
*/
void nw_shared_net(pointer(class nw_def scalar) scalar p)
{
	real matrix el, M, T
	real scalar wasvalued

	if (!nw_ties_only(p)) {
		M = p->get_matrix_unvalued_copy()
		p->set_edge(M :* (M * M))
		return
	}
	el = p->edgelist()
	el = select(el, el[., 3] :!= 0)
	wasvalued = p->is_valued_boolean()
	T = nw_shared_core(p->get_nodes(), el)
	p->set_edge_from_triplets(T[., 1], T[., 2], T[., 3], p->is_directed_boolean())
	p->set_valued(wasvalued)
}

/*
	nwsimmelian: the mutual ties that have a mutual neighbour in common (dense route: (M :* (M * M)) :!= 0 for the
	matrix M of mutual ties, M = A :* A').
*/
void nw_simmelian_net(pointer(class nw_def scalar) scalar p)
{
	real matrix el, A, M, T
	real colvector k1, k2, kk, ks, dk, u
	real scalar n, wasvalued, ma

	if (!nw_ties_only(p) | p->is_selfloop_boolean() == 1) {
		A = *p->get_matrix_unvalued()
		M = A :* A'
		_editmissing(M, 0)
		M = M :* (M * M)
		M = (M :!= 0)
		p->set_edge(M)
		return
	}
	n = p->get_nodes()
	wasvalued = p->is_valued_boolean()
	el = p->edgelist()
	el = select(el, (el[., 3] :!= 0) :& (el[., 3] :!= .) :& (el[., 1] :!= el[., 2]))
	if (rows(el) == 0) {
		p->set_edge_from_triplets(J(0, 1, 0), J(0, 1, 0), J(0, 1, 0), p->is_directed_boolean())
		p->set_valued(wasvalued)
		return
	}
	k1 = el[., 1] :* (n + 1) :+ el[., 2]
	k2 = el[., 2] :* (n + 1) :+ el[., 1]
	kk = k1 \ k2
	ks = sort(kk, 1)
	ma = rows(ks)
	// a key that occurs twice is an arc whose reverse is a tie as well: the arcs of the mutual ties
	dk = (ma > 1 ? ks[selectindex(ks[|1 \ ma - 1|] :== ks[|2 \ ma|])] : J(0, 1, .))
	if (rows(dk) == 0) {
		p->set_edge_from_triplets(J(0, 1, 0), J(0, 1, 0), J(0, 1, 0), p->is_directed_boolean())
		p->set_valued(wasvalued)
		return
	}
	u = floor(dk :/ (n + 1))
	T = nw_shared_core(n, (u, dk :- u :* (n + 1), J(rows(dk), 1, 1)))
	p->set_edge_from_triplets(T[., 1], T[., 2], J(rows(T), 1, 1), p->is_directed_boolean())
	p->set_valued(wasvalued)
}

/* nwpath, generate(): the network of the id-th path (one tie per step), on the nodes of p */
void nw_path_net(pointer(class nw_def scalar) scalar p, real matrix path, real scalar id)
{
	real scalar n, i, wasvalued
	real matrix net
	real rowvector pp

	n = p->get_nodes()
	// paths of different numbers of steps (equally long weighted paths) are padded with 0 on the right
	pp = path[id, .]
	pp = pp[1, (1..sum(pp :> 0))]
	if (nw_ties_only(p)) {
		wasvalued = p->is_valued_boolean()
		p->set_edge_from_triplets(pp[(1..cols(pp) - 1)]', pp[(2..cols(pp))]', J(cols(pp) - 1, 1, 1), p->is_directed_boolean())
		p->set_valued(wasvalued)
		return
	}
	net = J(n, n, 0)
	for (i = 1; i < cols(pp); i++) net[pp[i], pp[i + 1]] = 1
	p->set_edge(net)
}

/*
	Sparse generators of the network generators (nwring, nwrandom, nwsmall, nwpref): the ties as a list
	(ego, alter, 1), never an n x n matrix.  Where the random-number stream of the matrix version can be kept it is
	kept: the same numbers are drawn in the same order, so the same seed gives the same network.
*/
real matrix nw_ring_triplets(real scalar nodes, real scalar k)
{
	real colvector rws, y
	real matrix T
	real scalar i

	rws = (1::nodes)
	T = J(2 * k * nodes, 3, 1)
	for (i = 1; i <= k; i++) {
		y = editvalue(mod(rws :+ i, nodes), 0, nodes)
		T[|(2 * i - 2) * nodes + 1, 1 \ (2 * i - 1) * nodes, 2|] = (rws, y)
		y = editvalue(mod(rws :- i, nodes), 0, nodes)
		T[|(2 * i - 1) * nodes + 1, 1 \ (2 * i) * nodes, 2|] = (rws, y)
	}
	return(T)
}

/*
	nwrandom, prob(): the cell (i,j) is a tie when floor(uniform() + prob) = 1.  uniform(r, c) fills the matrix
	row by row, so drawing the rows in blocks gives the numbers of uniform(n, n); an undirected network takes
	the lower triangle (the dense route copies it to the upper one).
*/
real matrix nw_random_prob_triplets(real scalar nodes, real scalar prob, real scalar undirected, real scalar selfloop)
{
	real scalar blk, r0, r1, b
	real matrix U, V, out
	real colvector idx, rr, cc, v, keep, vv

	blk = max((1, floor(2e7 / nodes)))
	out = J(0, 3, .)
	for (r0 = 1; r0 <= nodes; r0 = r0 + blk) {
		r1 = min((r0 + blk - 1, nodes))
		b = r1 - r0 + 1
		U = uniform(b, nodes)
		V = floor(U :+ prob)
		vv = vec(V)
		idx = selectindex(vv :!= 0)
		if (rows(idx) == 0) continue
		rr = mod(idx :- 1, b) :+ r0
		cc = floor((idx :- 1) :/ b) :+ 1
		v = vv[idx]
		if (undirected) keep = selectindex((rr :> cc) :| ((rr :== cc) :& selfloop))
		else keep = selectindex((rr :!= cc) :| selfloop)
		if (rows(keep) == 0) continue
		out = out \ (rr[keep], cc[keep], v[keep])
	}
	if (undirected & rows(out) > 0) {
		keep = selectindex(out[., 1] :!= out[., 2])
		out = out \ (out[keep, 2], out[keep, 1], out[keep, 3])
	}
	return(out)
}

/* k different integers from 1..N, at random (rejection sampling on a vector of draws) */
real colvector nw_sample_distinct(real scalar N, real scalar k)
{
	real colvector u, x, p

	u = J(0, 1, .)
	while (rows(u) < k) {
		x = ceil(runiform(ceil(1.2 * (k - rows(u))) + 20, 1) :* N)
		x = editvalue(x, 0, 1)
		u = uniqrows(u \ x)
	}
	if (rows(u) > k) {
		p = unorder(rows(u))
		u = u[p[|1 \ k|]]
	}
	return(u)
}

/*
	nwrandom, density(): exactly floor(density * dyads) ties at random positions.  The matrix version shuffles all
	n^2 cells (a different random-number stream and O(n^2) memory and time); this draws the positions of the
	ties directly.  undirected: floor(ties / 2) pairs, as there.
*/
real matrix nw_random_density_triplets(real scalar nodes, real scalar density, real scalar undirected, real scalar selfloop)
{
	real scalar ties, k, N
	real colvector x, r, c, jj, lo, hi

	ties = floor(nodes * (nodes - (1 - selfloop)) * density)
	if (undirected == 0) {
		N = (selfloop ? nodes * nodes : nodes * (nodes - 1))
		if (ties > N) ties = N
		x = nw_sample_distinct(N, ties)
		if (selfloop) {
			r = floor((x :- 1) :/ nodes) :+ 1
			c = mod(x :- 1, nodes) :+ 1
		}
		else {
			r = floor((x :- 1) :/ (nodes - 1)) :+ 1
			jj = mod(x :- 1, nodes - 1) :+ 1
			c = jj :+ (jj :>= r)
		}
		return((r, c, J(rows(r), 1, 1)))
	}
	k = floor(ties / 2)
	if (selfloop) {
		N = nodes * (nodes + 1) / 2
		if (k > N) k = N
		x = nw_sample_distinct(N, k)
		// t = r(r-1)/2 + c, 1 <= c <= r
		r = ceil((sqrt(1 :+ 8 :* x) :- 1) :/ 2)
		r = r :- (r :* (r :- 1) :/ 2 :>= x)
		r = r :+ (r :* (r :+ 1) :/ 2 :< x)
		c = x :- r :* (r :- 1) :/ 2
	}
	else {
		N = nodes * (nodes - 1) / 2
		if (k > N) k = N
		x = nw_sample_distinct(N, k)
		// t = (r-1)(r-2)/2 + c, 1 <= c < r
		r = ceil((1 :+ sqrt(1 :+ 8 :* x)) :/ 2)
		r = r :- ((r :- 1) :* (r :- 2) :/ 2 :>= x)
		r = r :+ (r :* (r :- 1) :/ 2 :< x)
		c = x :- (r :- 1) :* (r :- 2) :/ 2
	}
	lo = c
	hi = r
	return((hi, lo, J(rows(hi), 1, 1)) \ (lo[selectindex(hi :!= lo)], hi[selectindex(hi :!= lo)], J(rows(selectindex(hi :!= lo)), 1, 1)))
}

/* is alter within k steps of ego on the ring (or equal to it): the band of the ring lattice */
real scalar nw_inside_band(real scalar nodes, real scalar k, real scalar ego, real scalar alter)
{
	real scalar inside

	inside = 0
	if (((ego - alter) <= k) & (ego >= alter)) inside = 1
	if (((ego - alter) > k) & (((alter + nodes) - ego) <= k)) inside = 1
	if (((alter - ego) <= k) & (alter >= ego)) inside = 1
	if (((alter - ego) > k) & (((ego + nodes) - alter) <= k)) inside = 1
	if (ego == alter) inside = 1
	return(inside)
}

/* nwsmall, shortcuts(): port of smallworldsk() with the ties in a hash instead of an n x n matrix; same draws */
real matrix nw_small_sk_triplets(real scalar nodes, real scalar k, real scalar shortcuts, real scalar directed)
{
	transmorphic A
	real matrix rewires, T
	real colvector rws, y, keys, sgn
	real scalar i, j, ry, alreadyRewired, wrongPick, rx_old, ry_old, K, sign1
	real scalar kk

	K = nodes + 1
	A = asarray_create("real", 1)
	rws = (1::nodes)
	for (i = 1; i <= k; i++) {
		y = editvalue(mod(rws :+ i, nodes), 0, nodes)
		for (j = 1; j <= nodes; j++) asarray(A, rws[j] * K + y[j], 1)
		y = editvalue(mod(rws :- i, nodes), 0, nodes)
		for (j = 1; j <= nodes; j++) asarray(A, rws[j] * K + y[j], 1)
	}
	rewires = runiform(shortcuts, 2)
	rewires[., 1] = ceil(rewires[., 1] :* nodes)
	if (directed == 0) {
		y = ceil(rewires[., 2] :* k)
		y = editvalue(mod(rewires[., 1] :+ y, nodes), 0, nodes)
		rewires[., 2] = y
	}
	if (directed == 1) {
		sgn = round(runiform(shortcuts, 1))
		sgn = J(shortcuts, 1, 1) :- (sgn :* 2)
		rewires[., 2] = editvalue(mod(rewires[., 1] :+ (ceil(rewires[., 2] :* k) :* sgn), nodes), 0, nodes)
	}
	for (i = 1; i <= shortcuts; i++) {
		alreadyRewired = 1
		while (alreadyRewired == 1) {
			alreadyRewired = 0
			if (!asarray_contains(A, rewires[i, 1] * K + rewires[i, 2])) {
				alreadyRewired = 1
				rewires[i, 1] = ceil(runiform(1, 1) * nodes)
				if (directed == 0) {
					rewires[i, 2] = runiform(1, 1)
					rewires[i, 2] = editvalue(mod(rewires[i, 1] :+ ceil(rewires[i, 2] :* k), nodes), 0, nodes)
				}
				if (directed == 1) {
					sign1 = round(runiform(1, 1))
					sign1 = 1 :- (sign1 :* 2)
					rewires[i, 2] = editvalue(mod(rewires[i, 1] :+ (ceil(rewires[i, 2] :* k) :* sign1), nodes), 0, nodes)
				}
			}
		}
		rx_old = rewires[i, 1]
		ry_old = rewires[i, 2]
		wrongPick = 1
		while (wrongPick == 1) {
			wrongPick = 0
			ry = ceil(runiform(1, 1) :* nodes)
			wrongPick = ((nw_inside_band(nodes, k, rx_old, ry) == 1) | asarray_contains(A, rx_old * K + ry))
		}
		asarray(A, rx_old * K + ry, 1)
		if (directed == 0) asarray(A, ry * K + rx_old, 1)
		if (asarray_contains(A, rx_old * K + ry_old)) asarray_remove(A, rx_old * K + ry_old)
		if (directed == 0) {
			if (asarray_contains(A, ry_old * K + rx_old)) asarray_remove(A, ry_old * K + rx_old)
		}
	}
	keys = asarray_keys(A)
	kk = rows(keys)
	T = J(kk, 3, 1)
	T[., 1] = floor(keys :/ K)
	T[., 2] = keys :- T[., 1] :* K
	return(T)
}

/* nwsmall, prob(): port of smallworldprob() with the ties in a hash instead of an n x n matrix; same draws */
real matrix nw_small_prob_triplets(real scalar nodes, real scalar k, real scalar prob, real scalar directed)
{
	transmorphic A
	real matrix T
	real colvector rws, y, keys
	real scalar i, j, ego, alter, alter_new, wrongPick, K

	K = nodes + 1
	A = asarray_create("real", 1)
	rws = (1::nodes)
	for (i = 1; i <= k; i++) {
		y = editvalue(mod(rws :+ i, nodes), 0, nodes)
		for (j = 1; j <= nodes; j++) asarray(A, rws[j] * K + y[j], 1)
		y = editvalue(mod(rws :- i, nodes), 0, nodes)
		for (j = 1; j <= nodes; j++) asarray(A, rws[j] * K + y[j], 1)
	}
	if (directed == 0) {
		for (ego = 1; ego <= nodes; ego++) {
			for (i = 1; i <= k; i++) {
				alter = mod((ego + i), nodes)
				if (alter == 0) alter = nodes
				if (runiform(1, 1) <= prob) {
					wrongPick = 1
					while (wrongPick == 1) {
						wrongPick = 0
						alter_new = ceil(runiform(1, 1) :* nodes)
						wrongPick = ((nw_inside_band(nodes, k, ego, alter_new) == 1) | asarray_contains(A, ego * K + alter_new))
					}
					if (asarray_contains(A, ego * K + alter)) asarray_remove(A, ego * K + alter)
					if (asarray_contains(A, alter * K + ego)) asarray_remove(A, alter * K + ego)
					asarray(A, ego * K + alter_new, 1)
					asarray(A, alter_new * K + ego, 1)
				}
			}
		}
	}
	if (directed == 1) {
		for (ego = 1; ego <= nodes; ego++) {
			for (i = (-k); i <= k; i++) {
				if (i != 0) {
					alter = mod((ego + i), nodes)
					if (alter == 0) alter = nodes
					if (runiform(1, 1) <= prob) {
						wrongPick = 1
						while (wrongPick == 1) {
							wrongPick = 0
							alter_new = ceil(runiform(1, 1) :* nodes)
							wrongPick = ((nw_inside_band(nodes, k, ego, alter_new) == 1) | asarray_contains(A, ego * K + alter_new))
						}
						if (asarray_contains(A, ego * K + alter)) asarray_remove(A, ego * K + alter)
						asarray(A, ego * K + alter_new, 1)
					}
				}
			}
		}
	}
	keys = asarray_keys(A)
	T = J(rows(keys), 3, 1)
	T[., 1] = floor(keys :/ K)
	T[., 2] = keys :- T[., 1] :* K
	return(T)
}

/*
	nwpref: port of prefattach() with the ties as a list.  A new node's picks come from rdiscrete() exactly as
	before (so the same seed gives the same network) up to 10,000 nodes, the largest vector rdiscrete() accepts;
	above that a pick proportional to the degrees is a uniformly chosen end point of the ties made so far.
*/
real matrix nw_pref_triplets(real scalar nodes, real scalar m0, real scalar m, real scalar prob, real scalar directed)
{
	real matrix T, probability
	real colvector degree, stubs, mypicks
	real scalar i, j, newpicks, pick, z, totaldeg, nT, nstub, big, u, nstub0

	big = (nodes > 10000)
	T = J(m0 * m0 + nodes * (directed ? 1 : 2) * max((m, m0)), 3, 1)
	nT = 0
	degree = J(nodes, 1, 0)
	for (i = 1; i <= m0; i++) {
		for (j = 1; j <= m0; j++) {
			nT++
			T[nT, 1] = i
			T[nT, 2] = j
		}
	}
	degree[|1 \ m0|] = J(m0, 1, m0)
	totaldeg = m0 * m0
	if (big) {
		stubs = J(m0 * m0 + nodes * 2 * max((m, m0)), 1, 0)
		nstub = 0
		for (i = 1; i <= m0; i++) {
			stubs[|nstub + 1 \ nstub + m0|] = J(m0, 1, i)
			nstub = nstub + m0
		}
	}
	z = min((m \ m0))
	for (i = (m0 + 1); i <= nodes; i++) {
		newpicks = 0
		mypicks = J(0, 1, .)
		if (!big) {
			if (runiform(1, 1) <= prob) probability = J((i - 1), 1, (1 / (i - 1)))
			else probability = degree :/ totaldeg
			if (probability == 1) probability = (1 \ 0)
		}
		else {
			u = -1
			nstub0 = nstub       // the picks of this node come from the ties made before it
		}
		while (newpicks < z) {
			if (big) {
				if (u < 0) u = (runiform(1, 1) <= prob)
				if (u == 1) pick = ceil(runiform(1, 1) * (i - 1))
				else pick = stubs[max((1, ceil(runiform(1, 1) * nstub0)))]
				if (pick < 1) pick = 1
			}
			else pick = rdiscrete(1, 1, probability)
			if (!any(mypicks :== pick)) {
				newpicks = newpicks + 1
				mypicks = mypicks \ pick
				nT++
				T[nT, 1] = i
				T[nT, 2] = pick
				degree[pick] = degree[pick] + 1
				totaldeg = totaldeg + 1
				if (big) {
					nstub++
					stubs[nstub] = pick
				}
				if (directed == 0) {
					nT++
					T[nT, 1] = pick
					T[nT, 2] = i
					degree[i] = degree[i] + 1
					totaldeg = totaldeg + 1
					if (big) {
						nstub++
						stubs[nstub] = i
					}
				}
			}
		}
	}
	return(T[|1, 1 \ nT, 3|])
}

/* distance sums of the nodes of a network, from its stored ties (see nwg_distsums()) */
real matrix nw_distance_sums(pointer(class nw_def scalar) scalar p, real scalar reverse, real scalar alpha)
{
	real matrix el

	el = p->edgelist()
	if (rows(el) > 0) el = select(el, el[., 3] :> 0)
	return(nwg_distsums(p->get_nodes(), el, reverse, alpha))
}

/*
	nwreach: turn the distance matrix of a network (unreachable pairs marked with the value `unreached') into its
	reachability matrix in place (1 where the pair is reachable, 0 where not; the diagonal stays as it is).  One n x n matrix; the expression route of nwreplace
	held several.
*/
void nw_reach_inplace(pointer(class nw_def scalar) scalar p, real scalar unreached)
{
	pointer(real matrix) scalar P
	real colvector d
	real scalar i, n

	P = p->get_matrix()
	n = p->get_nodes()
	d = diagonal(*P)
	for (i = 1; i <= n; i++) (*P)[i, .] = ((*P)[i, .] :!= unreached)
	_diag(*P, d)
	p->invalidate_sparse()
}

/*
	nwdropnodes: the matrix of the network without the nodes whose keep flag is 0 (keep: n x 1 of 0/1).  A network
	held as stored ties is cut tie by tie (the surviving ties are written into a k x k matrix; the n x n matrix is
	never built); the dense route cuts the matrix twice.  The diagonal of a network without self-loops is missing,
	as in the matrix the dense route returns.
*/
real matrix nw_dropnodes_matrix(pointer(class nw_def scalar) scalar p, real colvector keep)
{
	real matrix el, M, info
	real colvector newid, ok, o, eg, al, wt
	real scalar n, k, b

	if (!nw_ties_only(p)) {
		M = *p->get_matrix()
		return(select(select(M, keep), keep'))
	}
	n = p->get_nodes()
	k = sum(keep)
	newid = runningsum(keep)
	el = p->edgelist()
	if (rows(el) > 0) {
		ok = selectindex(keep[el[., 1]] :& keep[el[., 2]])
		el = el[ok, .]
	}
	M = J(k, k, 0)
	if (rows(el) > 0) {
		o = order((el[., 1], el[., 2]), (1, 2))
		eg = newid[el[o, 1]]
		al = newid[el[o, 2]]
		wt = el[o, 3]
		info = panelsetup(eg, 1)
		for (b = 1; b <= rows(info); b++) {
			M[eg[info[b, 1]], al[|info[b, 1] \ info[b, 2]|]] = wt[|info[b, 1] \ info[b, 2]|]'
		}
	}
	if (p->is_selfloop_boolean() != 1) _diag(M, .)
	return(M)
}

/*
	nwdropnodes for a network held as stored ties: the ties between the nodes that stay, as triplets (ego, alter,
	value) with the new node numbers (the same ties as the matrix of nw_dropnodes_matrix()).
*/
real matrix nw_dropnodes_triplets(pointer(class nw_def scalar) scalar p, real colvector keep)
{
	real matrix el
	real colvector newid, ok

	newid = runningsum(keep)
	el = p->edgelist()
	if (rows(el) == 0) return(J(0, 3, 0))
	ok = selectindex(keep[el[., 1]] :& keep[el[., 2]])
	if (rows(ok) == 0) return(J(0, 3, 0))
	return((newid[el[ok, 1]], newid[el[ok, 2]], el[ok, 3]))
}

/* 1 when the triplets (ego, alter, value) of n nodes are symmetric: every tie has its reverse with the same value */
real scalar nw_triplets_symmetric(real matrix T, real scalar n)
{
	real colvector k1, k2, o1, o2

	if (rows(T) == 0) return(1)
	k1 = T[., 1] :* (n + 1) :+ T[., 2]
	k2 = T[., 2] :* (n + 1) :+ T[., 1]
	o1 = order(k1, 1)
	o2 = order(k2, 1)
	return(all(k1[o1] :== k2[o2]) & all(T[o1, 3] :== T[o2, 3]))
}

/* replace the ties of a network by the list (ego, alter, value); the directed/valued flags stay as they were */
void nw_set_ties(pointer(class nw_def scalar) scalar p, real matrix T)
{
	real scalar wasvalued

	wasvalued = p->is_valued_boolean()
	p->set_edge_from_triplets(T[., 1], T[., 2], T[., 3], p->is_directed_boolean())
	p->set_valued(wasvalued)
}

/*
	Node-naming utilities shared by nwset.ado's own mat()/varlist
	ingestion and nwfromedge.ado's sparse-native construction (moved
	here from nwset.ado during the sparse-backend migration's
	nwfromedge rewiring, so both callers share one implementation
	instead of nwfromedge depending on nwset.ado's own Mata block
	having already been loaded first - a real, if latent, cross-file
	availability risk avoided by centralizing shared utilities in this
	always-loaded core file, matching first_index_match()'s own
	existing precedent).
*/
string matrix get_node_suffix(real scalar nodes){
	real matrix M
	string matrix S

	M = (1::nodes)
	S = strofreal(M)
	return(S)
}

/*
	Row pointers (length n+1, 1-based) of a CSR/CSC index from the ascending list of the row of every entry:
	entry k of row i is at rowptr[i] <= k < rowptr[i+1].  Vectorised (the loop over the entries cost seconds at
	a million ties).  A list that is not ascending, or holds a row outside 1..n, gets the loop it had before.
*/
real colvector nw_rowptr(real colvector r, real scalar n){
	real colvector cnt, rp
	real matrix info
	real scalar nnz, i, pos, ok

	nnz = rows(r)
	if (nnz == 0) return(J(n + 1, 1, 1))
	// (the conditions are tested one after the other: & and | evaluate both sides, and r[|2 \ nnz|] is invalid for one entry)
	ok = !hasmissing(r)
	if (ok) ok = (r[1] >= 1 & r[nnz] <= n)
	if (ok & nnz > 1) ok = all(r[|2 \ nnz|] :>= r[|1 \ nnz-1|])
	if (ok){
		info = panelsetup(r, 1)
		cnt = J(n, 1, 0)
		cnt[r[info[., 1], 1], 1] = info[., 2] - info[., 1] :+ 1
		return(1 \ (1 :+ runningsum(cnt)))
	}
	rp = J(n + 1, 1, 0)
	pos = 1
	for (i = 1; i <= n; i++){
		rp[i] = pos
		while (pos <= nnz){
			if (r[pos] != i) break
			pos = pos + 1
		}
	}
	rp[n + 1] = pos
	return(rp)
}

/*
	Column vector of the positions where the (column vector) condition m is
	true; 0x1 when none.  selectindex() returns a ROW vector for a 1x1 or
	empty condition, which breaks stacking with "\".
*/
real colvector nw_which(real colvector m){
	if (rows(m) == 0) return(J(0,1,0))
	if (!any(m)) return(J(0,1,0))
	return(colshape(selectindex(m), 1))
}

/*
	Collapses duplicate (ego,alter) rows to one, keeping the row with the
	highest rank (the last one in the order the edge list was given), and
	leaves the rows sorted by (ego, alter).  ego/alter/weight are changed
	in place.  An empty rank means "no duplicates possible" (nothing done).
*/
void nw_triplets_lastwins(real colvector ego, real colvector alter, real colvector weight, real colvector rank){
	real colvector key, ord, sk

	if (rows(rank) != rows(ego) | rows(ego) < 2) return
	key = ego :* (max((ego \ alter)) + 1) :+ alter
	ord = order((key, rank), (1, 2))
	sk = key[ord]
	ord = ord[colshape(selectindex((sk[1::rows(sk)-1] :!= sk[2::rows(sk)]) \ 1), 1)]
	ego = ego[ord]
	alter = alter[ord]
	weight = weight[ord]
}

string matrix get_nodenames_from_string(string scalar s, real scalar z, string scalar def){
	string matrix nodenames

	nodenames = (tokens(s,","))'
	nodenames = select(nodenames, (J(rows(nodenames),1, ","):!= nodenames))
	return(get_nodenames_from_vector(nodenames, z, def))
}

/*
	Same rules as get_nodenames_from_string(), for a label column vector
	that is already in Mata (so nwfromedge never has to pass node labels
	through a Stata macro, which BE caps at 264,408 characters): duplicate
	labels -> default names def+1..z; too few -> padded with default names;
	too many -> truncated to z. The duplicate check sorts (O(n log n))
	instead of comparing every pair (O(n^2)).
*/
string matrix get_nodenames_from_vector(string colvector nodenames, real scalar z, string scalar def){
	string matrix nodenamesrest
	string colvector sorted

	if (rows(nodenames) > 1){
		sorted = sort(nodenames, 1)
		if (any(sorted[2::rows(sorted)] :== sorted[1::rows(sorted)-1])){
			return(J(z,1,def) + get_node_suffix(z))
		}
	}

	if (rows(nodenames)< z){
		nodenamesrest = (J(z,1,def) + get_node_suffix(z))
		if (rows(nodenames) > 0) nodenamesrest[(1::rows(nodenames))] = nodenames
		return(nodenamesrest)
	}
	if (rows(nodenames)> z){
		return(nodenames[(1::z)])
	}
	return(nodenames)
}

/*
	Node-label string for the Stata macros _nwsyntax (`labs') and _nwname
	(r(labs)) export: comma-joined, or "" when the result would come near
	Stata's macro length limit (264,408 characters in Stata/BE), because
	an over-long macro makes every later `macro' substitution on that line
	fail with r(920).  Commands that need the labels of a big network
	read them from Mata.
*/
string scalar nw_labs_string(string rowvector names){
	if (cols(names) == 0) return("")
	if (sum(strlen(names)) + cols(names) > 200000) return("")
	return(invtokens(names, ","))
}

/*
	nw_group_counts(x, cw): the distinct values of x (missing last) and the
	sum of the weights cw of the entries holding each, as a two column matrix.
*/
real matrix nw_group_counts(real colvector x, real colvector cw){
	real colvector p, xs, cs, d, cum, ends, cnt
	real scalar m

	m = rows(x)
	if (m == 0) return(J(0, 2, 0))
	p = order(x, 1)
	xs = x[p]
	cs = cw[p]
	d = J(m, 1, 0)
	d[1] = 1
	if (m > 1) d[|2 \ m|] = xs[|2 \ m|] :!= xs[|1 \ m-1|]
	cum = runningsum(cs)
	ends = nw_which(d)
	// last row of every group
	// (with a single group there is no earlier group to end)
	ends = (rows(ends) > 1 ? (ends[|2 \ rows(ends)|] :- 1) : J(0, 1, 0)) \ m
	cnt = cum[ends]
	if (rows(ends) > 1) cnt = cnt - (0 \ cnt[|1 \ rows(ends)-1|])
	return((xs[nw_which(d)], cnt))
}

/*
	nwplotmatrix (plotmatrix's data): the cells of matrix `matname' stacked
	column by column into variables _stack (column number) and col1 (value,
	float like svmat made it) of the data in memory, which must already have
	rows(M)*cols(M) observations.
*/
void nw_pm_cells(string scalar matname){
	real matrix M

	M = st_matrix(matname)
	(void) st_addvar((cols(M) < 32740 ? "int" : "long"), "_stack")
	(void) st_addvar("float", "col1")
	st_store(., "_stack", vec(J(rows(M), 1, 1..cols(M))))
	st_store(., "col1", vec(M))
}

/*
	nwplotmatrix: replaces the data in memory (_stack, col1: one observation
	per cell) by the five corners of every cell's box, five observations per
	cell in the order of (_stack, row): y (row number), yy and xx (corner
	coordinates, the fifth observation of a box missing so that the boxes are
	not joined) and cb (the colour level: j-1 when split[j-1] <= col1 <
	split[j]).  The same variables the stack/expand/bysort sequence made,
	built directly (the old way took 8 s for 1,000 nodes, this about 1 s).
*/
void nw_pm_boxes(real rowvector split, real scalar diff){
	real scalar n2, nx, ny, K, j
	real colvector col1, stk, y, cb, sg, r5, yy, xx, hit, five
	real matrix rep

	n2 = st_nobs()
	stk = st_data(., "_stack")
	col1 = st_data(., "col1")
	nx = max(stk)
	ny = n2 / nx
	y = mod((1::n2) :- 1, ny) :+ 1
	K = cols(split)
	cb = J(n2, 1, .)
	for (j = 2; j <= K; j++){
		hit = selectindex((col1 :< split[j]) :& (col1 :>= split[j-1]))
		if (length(hit) > 0) cb[hit] = J(length(hit), 1, j - 1)
	}
	if (K > 0){
		hit = selectindex(col1 :== split[K])
		if (length(hit) > 0) cb[hit] = J(length(hit), 1, K)
	}
	stata("quietly drop _all")
	st_addobs(5 * n2)
	rep = J(5, 1, 1)
	r5 = mod((1::5*n2) :- 1, 5) :+ 1
	(void) st_addvar((nx < 32740 ? "int" : "long"), "_stack")
	(void) st_addvar("float", "col1")
	(void) st_addvar("float", "y")
	(void) st_addvar("float", "yy")
	(void) st_addvar("float", "xx")
	(void) st_addvar("float", "cb")
	stk = vec(rep * stk')
	y = vec(rep * y')
	st_store(., "_stack", stk)
	st_store(., "col1", vec(rep * col1'))
	st_store(., "y", y)
	// corners 1,2: y+diff, corners 3,4: y-diff; corners 1,4: column+diff,
	// corners 2,3: column-diff; corner 5 missing (the boxes are not joined)
	sg = (r5 :<= 2) :- ((r5 :>= 3) :& (r5 :<= 4))
	yy = -1 :* (y :+ diff :* sg) :+ 1
	xx = stk :+ diff :* (((r5 :== 1) :| (r5 :== 4)) :- ((r5 :== 2) :| (r5 :== 3)))
	five = selectindex(r5 :== 5)
	yy[five] = J(length(five), 1, .)
	xx[five] = J(length(five), 1, .)
	st_store(., "yy", yy)
	st_store(., "xx", xx)
	st_store(., "cb", vec(rep * cb'))
}

/*
	Export writers (nwexport): the text a Stata-level `file write' loop used
	to produce one tie at a time, built in blocks and appended with fwrite().
	Numbers are written the way a macro expansion of `local x = ...' shows
	them (%18.0g), so the files are byte-for-byte what the loops wrote.
*/
string colvector nw_exp_num(real colvector x){
	return(strofreal(x, "%18.0g"))
}

/*
	Append the tie rows held in the data in memory (variables vk, vl: node
	numbers, vv: tie value) to fname: head, then newline, K, L, V per row
	(and the reversed row L, K, V right after it when `both'), then tail.
*/
void nw_exp_ties(string scalar fname, string scalar vk, string scalar vl, string scalar vv,
		real scalar both, string scalar head, string scalar tail){
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector ks, ls, vs, s

	nl = char(10)
	fh = fopen(fname, "a")
	fwrite(fh, head)
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk){
		b = min((a + chunk - 1, n))
		ks = nw_exp_num(st_data((a::b), vk))
		ls = nw_exp_num(st_data((a::b), vl))
		vs = nw_exp_num(st_data((a::b), vv))
		s = nl :+ ks :+ " " :+ ls :+ " " :+ vs
		if (both) s = s :+ (nl :+ ls :+ " " :+ ks :+ " " :+ vs)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, tail)
	fclose(fh)
}

/*
	Pajek vertex block: (re)create fname with "*Vertices n" and one
	`i   "label"' row per node, the labels read from the first n rows of
	variable vname.
*/
void nw_exp_pajek_vertices(string scalar fname, string scalar vname, real scalar n, | real scalar n1){
	real scalar fh
	string scalar nl
	string colvector lab

	nl = char(10)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	// a two-mode network: "*Vertices n n1", the first n1 vertices are the nodes of the first mode (Pajek's bipartite format)
	fwrite(fh, "*Vertices " + strofreal(n, "%18.0g") + (args() == 4 ? " " + strofreal(n1, "%18.0g") : "") + nl)
	if (n > 0){
		lab = st_sdata((1::n), vname)
		fwrite(fh, invtokens((nw_exp_num((1::n)) :+ "   " :+ char(34) :+ lab :+ char(34) :+ nl)', ""))
	}
	fclose(fh)
}

/*
	UCINET header: "dl n=", format, the comma separated labels (every label,
	whatever the number of nodes), "data:".
*/
void nw_exp_ucinet_head(string scalar fname, string rowvector names){
	real scalar fh
	string scalar nl

	nl = char(10)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	fwrite(fh, "dl n=" + strofreal(cols(names), "%18.0g") + nl + "format = edgelist1" + nl + "labels:" + nl + invtokens(names, ",") + nl + "data:")
	fclose(fh)
}

/*
	UCINET DL file of a two-mode network: a rectangular full matrix (nr rows = mode-1 nodes, nc columns = mode-2
	nodes) with the row and column labels; ties in a mode are not part of the format.
*/
void nw_exp_ucinet_rect(string scalar fname, pointer(class nw_def scalar) scalar p)
{
	real matrix W
	real colvector i1, i2
	real scalar fh, i
	string scalar nl
	string rowvector nm, md
	string colvector s

	nl = char(10)
	nm = p->get_nodenames()
	md = p->get_modes()
	i1 = selectindex(md' :== "1")
	i2 = selectindex(md' :== "2")
	W = editmissing((*p->get_matrix())[i1, i2], 0)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	fwrite(fh, "dl nr=" + strofreal(rows(i1), "%18.0g") + " nc=" + strofreal(rows(i2), "%18.0g") + nl + "format = fullmatrix" + nl)
	fwrite(fh, "row labels:" + nl + invtokens(nm[i1], ",") + nl + "col labels:" + nl + invtokens(nm[i2], ",") + nl + "data:" + nl)
	for (i = 1; i <= rows(i1); i++) {
		fwrite(fh, invtokens(strofreal(W[i, .], "%18.0g")) + nl)
	}
	fclose(fh)
}

/*
	GML: header and node blocks (labels from the first n rows of vname);
	nw_exp_gml_edges() then appends the edge blocks and the closing bracket.
*/
/*
	Tie values as they are listed, tabulated and matched by nwrecode: a value
	that is stored with float precision only (a float variable or matrix, such
	as .100000001490) is given as typed (.1); every other value is exact.
	Integers are never changed.
*/
real colvector nw_typedvalue(real colvector v){
	real colvector r, sel, t, ok

	r = v
	if (rows(v) == 0) return(r)
	sel = nw_which((v :< .) :& (v :!= trunc(v)))
	if (rows(sel) == 0) return(r)
	// strofreal() keeps about 7 digits; accepted only if it is the same float
	t = strtoreal(strofreal(v[sel]))
	ok = (floatround(v[sel]) :== v[sel]) :& (floatround(t) :== v[sel])
	if (!any(ok)) return(r)
	r[sel[nw_which(ok)]] = t[nw_which(ok)]
	return(r)
}

/*
	Numbers as text without losing digits: 15 significant digits when that
	reads back exactly, 17 otherwise (strofreal() with the default format
	keeps 7 digits, and 3 from 1e7 on).
*/
string colvector nw_realstr(real colvector x)
{
	string colvector s, s17
	real colvector bad

	if (rows(x) == 0) return(J(0, 1, ""))
	s = strtrim(strofreal(x, "%21.15g"))
	// select() rather than selectindex(): on a single value selectindex() returns a 1 x 0 row vector when nothing is
	// selected, and the assignment below then failed (r(3200)) for a network with exactly one tie
	bad = select((1::rows(x)), (strtoreal(s) :!= x) :& (x :< .))
	if (rows(bad) > 0){
		s17 = strtrim(strofreal(x[bad], "%21.17g"))
		s[bad] = s17
	}
	return(s)
}

void nw_exp_gml_nodes(string scalar fname, real scalar directed, string scalar vname, real scalar n, | string scalar mname){
	real scalar fh
	string scalar nl
	string colvector lab, mod

	nl = char(10)
	(void) _unlink(fname)
	fh = fopen(fname, "w")
	fwrite(fh, "graph [" + nl + "  directed " + (directed ? "1" : "0") + nl)
	if (n > 0){
		lab = st_sdata((1::n), vname)
		// a two-mode network: the attribute nwmode (1 or 2) of every node (igraph: V(g)$type <- V(g)$nwmode == 2)
		mod = (args() == 5 ? (nl + "    nwmode ") :+ strofreal(st_data((1::n), mname), "%18.0g") : J(n, 1, ""))
		fwrite(fh, invtokens((("  node [" + nl + "    id ") :+ strofreal((1::n)) :+ (nl + "    label ") :+ char(34) :+ lab :+ char(34) :+ mod :+ (nl + "  ]" + nl))', ""))
	}
	fclose(fh)
}

void nw_exp_gml_edges(string scalar fname, string scalar vk, string scalar vl, string scalar vv){
	real scalar fh, n, a, b, chunk
	string scalar nl
	string colvector s

	nl = char(10)
	fh = fopen(fname, "a")
	n = st_nobs()
	chunk = 200000
	for (a = 1; a <= n; a = a + chunk){
		b = min((a + chunk - 1, n))
		s = ("  edge [" + nl + "    source ") :+ strofreal(st_data((a::b), vk)) :+ (nl + "    target ") :+ strofreal(st_data((a::b), vl)) :+ (nl + "    value ") :+ nw_realstr(st_data((a::b), vv)) :+ (nl + "  ]" + nl)
		fwrite(fh, invtokens(s', ""))
	}
	fwrite(fh, "]" + nl)
	fclose(fh)
}

/*
	Keeping a newly declared network aligned with the rows of the data
	(fix for the long-standing "nwset, mat() re-sorts the dataset under
	existing networks" problem, see GOTCHA.md).

	The dataset holds one row per node, labelled by _nwnode, in the
	node order of the networks already in memory; node attributes are
	read by row position.  _nwdatasync merges by node label and then
	sorts the rows into the node order of the network it syncs to.  A
	new network that lists the same nodes in a different order (most
	often an unlabelled mat(), which got the default labels n1, n2, ...
	while, e.g., glasgow's rows are n1, n10, n11, ...) therefore
	re-sorted the rows under all existing networks and silently
	misaligned every positional attribute read for them.

	nw_rowlabels(): the labels of rows 1..z (_nwnode) if they are unique
	and non-blank, otherwise an empty vector (further rows may belong to
	networks over other nodes).  nwset uses it (nw_rowlabels_or()) as the
	default labels of an unlabelled network of matching size, if the
	rows are in the node order of a network in memory: node i of a
	matrix is observation i of the data.

	nw_align_to_rows(): if the network's node labels are a permutation
	of the existing node set and the rows are in the node order of
	another network in memory, reorder the network's nodes (edges, node
	labels and node variable names together) into the row order of the
	data, so that _nwdatasync has nothing to re-sort.  Node identity is
	carried by the labels, so this changes no tie.
*/
string rowvector nw_rowlabels(real scalar z, string scalar v){
	string colvector lab
	real scalar vi

	vi = _st_varindex(v)
	if (vi >= . | z < 1 | st_nobs() < z) return(J(1,0,""))
	if (!st_isstrvar(vi)) return(J(1,0,""))
	lab = st_sdata((1::z), vi)
	if (any(lab :== "")) return(J(1,0,""))
	if (rows(uniqrows(lab)) != z) return(J(1,0,""))
	return(lab')
}

/*
	nw_rows_aligned(): 1 if rows 1..n of the data are in the node order
	of network p (or if the data carry no node labels to check), else 0.
	nw_same_nodeorder(): 1 if two networks list the same node labels in
	the same order.  Used by _nwrowalign.ado.
*/
real scalar nw_rows_aligned(pointer(class nw_def scalar) scalar p, string scalar v){
	string rowvector nm
	real scalar vi, n

	vi = _st_varindex(v)
	if (vi >= .) return(1)
	if (!st_isstrvar(vi)) return(1)
	nm = p->get_nodenames()
	n = cols(nm)
	if (st_nobs() < n) return(0)
	return(st_sdata((1::n), vi)' == nm)
}

real scalar nw_same_nodeorder(pointer(class nw_def scalar) scalar p, pointer(class nw_def scalar) scalar q){
	return(p->get_nodenames() == q->get_nodenames())
}

/*
	nw_rows_follow_net(): 1 if rows 1..n of the data (labels lab) are in
	the node order of a network in memory other than p.  Only then do the
	rows carry a node order to keep; after a network over a different
	node set has re-sorted them, they follow no network, and a new network
	is left to _nwdatasync as before (which re-sorts the rows into its
	order, e.g. back into the order of the networks it was derived from).
*/
real scalar nw_rows_follow_net(string rowvector lab, pointer(class nw_def scalar) rowvector others, | pointer(class nw_def scalar) scalar p){
	real scalar k

	for (k = 1; k <= cols(others); k++) {
		if (others[k] == NULL) continue
		if (args() >= 3) if (others[k] == p) continue
		if (others[k]->get_nodes() != cols(lab)) continue
		if (others[k]->get_nodenames() == lab) return(1)
	}
	return(0)
}

string rowvector nw_rowlabels_or(string rowvector deflab, string scalar v, pointer(class nw_def scalar) rowvector others){
	string rowvector lab

	lab = nw_rowlabels(cols(deflab), v)
	if (cols(lab) != cols(deflab)) return(deflab)
	if (!nw_rows_follow_net(lab, others)) return(deflab)
	return(lab)
}

// says which network's node order a newly declared network was given through the rows of the data
void nw_note_followed(pointer(class nw_def scalar) scalar p, pointer(class nw_def scalar) rowvector others, string rowvector lab){
	pointer(class nw_def scalar) scalar q
	real scalar k

	if (substr(p->get_name(), 1, 2) == "__") return
	for (k = 1; k <= cols(others); k++) {
		q = others[k]
		if (q == NULL) continue
		if (q == p) continue
		if (substr(q->get_name(), 1, 2) == "__") continue
		if (q->get_nodes() != cols(lab)) continue
		if (q->get_nodenames() != lab) continue
		printf("{txt}{p 0 0 2}(note: network {bf:%s} has the same node names as network {bf:%s} in another order; its nodes are listed in the order of {bf:%s}, the order of the rows of the data){p_end}\n", p->get_name(), q->get_name(), q->get_name())
		return
	}
}

void nw_align_to_rows(pointer(class nw_def scalar) scalar p, string scalar v, pointer(class nw_def scalar) rowvector others){
	string rowvector nm, lab, nv
	real colvector o1, o2, perm
	real matrix E
	real scalar n

	if (p->is_2mode_boolean()) return
	nm = p->get_nodenames()
	n = cols(nm)
	lab = nw_rowlabels(n, v)
	if (cols(lab) != n | n == 0) return
	if (lab == nm) return
	if (!nw_rows_follow_net(lab, others, p)) return
	if (rows(uniqrows(nm')) != n) return
	o1 = order(nm', 1)
	o2 = order(lab', 1)
	if (nm[o1'] != lab[o2']) return
	perm = J(n, 1, .)
	perm[o2] = o1
	E = (*p->get_matrix())[perm, perm]
	nv = p->get_nodesvar()
	p->set_edge(E)
	p->set_nodenames(nm[perm'])
	if (cols(nv) == n) p->set_nodesvar(nv[perm'])
	nw_note_followed(p, others, lab)
}

// rows without node names, one per node: give them the names nm, in this order (see nw_align_to_networks())
void nw_name_rows(string rowvector nm, string scalar v, string scalar netname){
	real scalar idx
	string scalar tmp

	if (v == "") return
	if (st_nobs() != cols(nm)) return
	// the data had node names and lost them (characteristic nwnamed): they are never given back by position
	if (st_global("_dta[nwnamed]") != "") return
	idx = _st_varindex(v)
	if (idx < .) {
		if (!st_isstrvar(idx)) return
		if (any(st_sdata(., idx) :!= "")) return
	}
	// the new variable first: dropping the only variable of a data set would also drop its observations
	tmp = st_tempname()
	(void) st_addvar(max((40, max(strlen(nm)))), tmp)
	st_sstore(., tmp, nm')
	if (idx < .) st_dropvar(v)
	st_varrename(tmp, v)
	st_global("_dta[nwnamed]", "1")
	st_global("NW_BYPOS", netname)
}

/*
	One node order for one set of node names. The same node name means the same node: networks with the same names
	describe the same nodes in other relations or at other times. Commands that combine two networks (nwqap,
	nwcorrelate, nwgenerate, nwreplace, the covariate and wave options of the model commands, ...) take node i of the
	one for node i of the other, and one data set serves the node attributes of all of them. A network whose node
	names are the same set as those of a network in memory therefore takes over that network's node order, also when
	the data of the first are no longer in memory. This holds for the names n1, n2, ... that nwset makes up as for
	names that were given. Ties and names move together, so no tie changes. If a network in memory already lists the
	names in the same order, nothing happens; otherwise the order of the first network in memory with the same names
	is taken. A two-mode network takes over the order of a two-mode network only, and only when every name has the
	same mode in both. Temporary networks of commands (names starting with __) are neither changed nor followed.

	nodenamevar (optional, the creation routes): rows of the data that have no node names yet, one per node, belong
	to the nodes in the order in which the network was declared. They get these names before the network is
	reordered; global NW_BYPOS tells _nwdatasync to say so.
*/
void nw_align_to_networks(pointer(class nw_def scalar) scalar p, pointer(class nw_def scalar) rowvector others, | string scalar nodenamevar){
	pointer(class nw_def scalar) scalar q, first
	string rowvector nm, qn
	string colvector sorted
	real colvector pos, inv
	real matrix E, ev
	string rowvector nv
	real scalar n, k, two
	string rowvector qm

	if (substr(p->get_name(), 1, 2) == "__") return
	two = p->is_2mode_boolean()
	nm = p->get_nodenames()
	n = cols(nm)
	if (n < 2) return
	sorted = sort(nm', 1)
	if (rows(uniqrows(sorted)) != n) return
	first = NULL
	for (k = 1; k <= cols(others); k++) {
		q = others[k]
		if (q == NULL) continue
		if (q == p) continue
		if (q->get_nodes() != n) continue
		if (q->is_2mode_boolean() != two) continue
		if (substr(q->get_name(), 1, 2) == "__") continue
		qn = q->get_nodenames()
		if (qn == nm) return
		if (first == NULL) {
			if (sort(qn', 1) == sorted) {
				if (!two) first = q
				else {
					// the same node has the same mode in both
					qm = q->get_modes()
					if (cols(qm) == n & cols(p->get_modes()) == n) {
						if (qm == p->get_modes()[nw_label_positions(nm, qn)']) first = q
					}
				}
			}
		}
	}
	if (first == NULL) return
	if (args() == 3) nw_name_rows(nm, nodenamevar, p->get_name())
	qn = first->get_nodenames()
	// old node pos[k] becomes node k
	pos = nw_label_positions(nm, qn)
	ev = *(p->get_eventlist())
	if (n <= 2000) {
		// the whole matrix is permuted, so that every cell keeps its value (also the missing cells between two
		// nodes of one mode)
		qm = two ? p->get_modes() : J(1, 0, "")
		E = (*p->get_matrix())[pos, pos]
		nv = p->get_nodesvar()
		p->set_edge(E)
		p->set_nodenames(qn)
		if (cols(nv) == n) p->set_nodesvar(nv[pos'])
		if (cols(qm) == n) p->set_modes(qm[pos'])
	}
	else {
		nw_reorder_to_labels(p, qn)
		if (two) p->clean_matrix_2mode()
	}
	if (rows(ev) > 0 & cols(ev) >= 2) {
		inv = J(n, 1, .)
		inv[pos] = (1::n)
		ev[., 1] = inv[ev[., 1]]
		ev[., 2] = inv[ev[., 2]]
		p->set_eventlist(ev)
	}
	printf("{txt}{p 0 0 2}(note: network {bf:%s} has the same node names as network {bf:%s} in another order; its nodes are listed in the order of {bf:%s}){p_end}\n", p->get_name(), first->get_name(), first->get_name())
}

/*
	Two-mode network built from an edge list: puts the mode-1 nodes first (in their order) and the mode-2 nodes after
	them, the layout every two-mode command assumes (mode 1 = nodes 1..n1). nwfromedge numbers the nodes by sorting
	the labels of both modes together, so string identifiers (or a mix of numeric and string ones) whose mode-2
	labels sort first (e.g. persons "P1" and organisations "O1") gave a network whose node order did not follow the
	modes.
*/
void nw_modes_first(pointer(class nw_def scalar) scalar p){
	string rowvector m, nv
	real colvector md, perm
	real matrix E

	m = p->get_modes()
	md = strtoreal(m)'
	if (rows(md) < 2) return
	perm = order((md, (1::rows(md))), (1, 2))
	if (perm == (1::rows(md))) return
	E = (*p->get_matrix())[perm, perm]
	nv = p->get_nodesvar()
	p->set_edge(E)
	p->set_nodenames(p->get_nodenames()[perm'])
	if (cols(nv) == rows(perm)) p->set_nodesvar(nv[perm'])
	p->set_modes(m[perm'])
}

/*
	Puts the nodes of a network into the order of the labels lab (the same set of labels); nothing happens when the
	labels are not exactly the node names. nwuse uses it to give a two-mode network the node order it was saved in.
*/
void nw_reorder_to_labels(pointer(class nw_def scalar) scalar p, string rowvector lab){
	string rowvector nm, nv, m
	real colvector perm, inv
	real matrix el
	real scalar n, wasvalued

	nm = p->get_nodenames()
	n = cols(nm)
	if (n < 2 | cols(lab) != n) return
	if (lab == nm) return
	perm = nw_label_positions(nm, lab)
	if (any(perm :== 0)) return
	if (rows(uniqrows(perm)) != n) return
	nv = p->get_nodesvar()
	m = p->get_modes()
	// tie by tie (no n x n matrix: a saved two-mode network can be larger than the dense limit); the old node
	// perm[k] becomes node k
	inv = J(n, 1, .)
	inv[perm] = (1::n)
	el = p->edgelist()
	wasvalued = p->is_valued_boolean()
	p->set_edge_from_triplets(inv[el[., 1]], inv[el[., 2]], el[., 3], p->is_directed_boolean())
	p->set_valued(wasvalued)
	p->set_nodenames(nm[perm'])
	if (cols(nv) == n) p->set_nodesvar(nv[perm'])
	if (cols(m) == n) p->set_modes(m[perm'])
}

/* the labels of a "label=mode,label=mode,..." string (a comma inside a label is kept: pairs end after "=mode,") */
string rowvector nw_labels_from_modestring(string scalar s){
	string rowvector pr

	if (s == "") return(J(1, 0, ""))
	pr = nw_splitchunks(ustrregexra(s, "(=[0-9.]*),", "$1" + char(1)), char(1), "")
	return(substr(pr, 1, strlen(pr) :- strpos(strreverse(pr), "=")))
}

string matrix get_nodenames_from_var(string scalar v, real scalar z, string scalar def){
	string scalar s

	s = invtokens(st_sdata((1,z), v))
	return(get_nodenames_from_string(s, z, def))
}




/*
void `NWdef'::export_gexf(string scalar fname){
	real scalar fh_out, i
	string scalar line
	string matrix elist
	
	if (fileexists(fname)){
		unlink(fname)
	}
	
	fh_out = fopen(fname, "w")
	fput(fh_out,`"<?xml version=”1.0” encoding=”UTF−8”?>"')
	fput(fh_out,`"<gexf xmlns=”http://www.gexf.net/1.2draft""')
	fput(fh_out,`"      xmlns:xsi=”http://www.w3.org/2001/XMLSchema−instance”"')
	fput(fh_out,`"      xsi:schemaLocation=”http://www.gexf.net/1.2draft"')
	fput(fh_out,`"                          http://www.gexf.net/1.2draft/gexf.xsd”"')
	fput(fh_out,`"      version=”1.2”>"')
	fput(fh_out,`"   <meta lastmodifieddate=”2009−03−20”>"')
	fput(fh_out,`"      <creator>nwcommands.org</creator>"')
	fput(fh_out,`"      <description>`r(netname)'</description>"')
	fput(fh_out,`"   </meta>"')
	
	// General network characteristics
	if (is_directed_boolean()){
		fput(fh_out,`"   <graph defaultedgetype="directed">"')
	}
	else {
		fput(fh_out,`"   <graph defaultedgetype="undirected">"')
	}
	
	// Insert nodes
	fput(fh_out,`"      <nodes>"')
	for(i = 1 ; i <= get_nodes(); i++){
		line = `"        <node id=""' + nodes[i] + `"" label = "' + nodes[i] + `"">"'
		// TODO - insert node viz:attributes
		fput(fh_out,line)
	}
	fput(fh_out,`"      </nodes>"')
	
	// Insert edges
	fput(fh_out,`"      <edges>"')
	elist = get_edgelist(is_directed_boolean()==0)
	fput(fh_out,`"      </edges>"')
	for (i = 1 ; i < rows(elist); i++){
		line = `"        <edge id=""' + strofreal(i) + `"" source=""' + elist[i,1] + `"" target=""' + elist[i,2] + `""/>"'
		// TODO - insert edge viz:attributes
		fput(fh_out,line)
	}
	fput(fh_out,`"   </graph>"')
	fput(fh_out,`"</gefx>"')	
}*/

real matrix `NWdef'::calculate_shortestpaths_dijkstra() {
	real scalar i, n, m, k,l
	real matrix D, adjlist
	
	n = get_nodes()
	adjlist = get_adjlist()
	D = J(n,n,.)
	l = 1
	for(i = 1; i <= n; i++) {
		l = m
		m = mod(floor(10 * i/n),10) * 10
		if (m != l & m != 0) {
			printf("{txt}..%2.0f", m)
			displayflush()
		}
		D[i,.] = (single_source_dijkstra(adjlist, i)[.,1])' 
	}
	return(D)
}

real scalar `NWdef'::get_nodeid_from_nodename(string n){
	if (has_node(n)){
		return(select((1::get_nodes())', get_nodenames() :== n))
	}
	else {
		return(-1)
	}
}


real scalar `NWdef'::has_node(string scalar n) {
	return(sum(get_nodenames():==n))
}

real matrix `NWdef'::single_source_dijkstra(real matrix adjlist, real scalar s){
	real matrix d, n, pred, u_tuple
	string matrix color
	real scalar w, i, wx, j, v, u, u_dist, cond1, cond2, stop
	
	w = (*get_matrix())
	
	class priorityQueue Q
	
	
	Q = priorityQueue()
	n = cols(w)
	
	d = J(n,1,.)
	color = J(n,1,"white")
	pred = J(n,(n+1),.)

	d[s] = 0
	pred[s,1] = -1
	
	
	// check for isolates
	if (adjlist[s,1]==.) {
		return(d,pred)
	}

	else {
	for (i = 1; i <= n; i++){
		if (i == s) {
			Q.insert(0)
		}
		else {
			wx = w[s,i]
			if (wx == 0){
				wx = .
			}
			Q.insert(wx)
		}
	}

	while (Q.isEmpty() == 0){
		//"Q first"
		//Q.show()
		u_tuple = Q.removeMin()
		//"Q second"
		//Q.show()
		u_dist = u_tuple[1]
		u = u_tuple[2]
		i = 1
		stop = 0
		while (adjlist[u,i] != . & stop == 0) {
			v = adjlist[u,i]
			cond1 = ((d[u] + w[u,v]) <= d[v])
			cond2 = ((d[u] + w[u,v]) == d[v])
			if (cond1 == 1){
				d[v] = d[u] + w[u,v]
				Q.changeKeyIndex(v,d[v])
				if (cond2 == 1) {
					if (pred[v,(n+1)] == .) {
						pred[v,1] = u
						pred[v,(n+1)] = 2
					}
					else {
						pred[v,pred[v,(n+1)]] = u
						pred[v,(n+1)] = pred[v,(n+1)] + 1
					}
				}
				else {
					pred[v,.] = J(1,(n+1),.)
					pred[v,1] = u
					pred[v,(n+1)] = 2
				}
			}
			i = i + 1
			if (i > cols(adjlist)) {
				i = i - 1
				stop = 1
			}
		}
		color[u] = "black"
	}
	return(d, pred)
	}
} 

/*
	Avoids forcing dense materialization on a sparse-natively-built network
	(edge_dense_built == `False') that hasn't needed one yet: reads min/max
	straight from the sparse weight store instead of *get_matrix(). Falls
	back to the dense read otherwise (unaffected, matches original
	behavior exactly). An all-zero/no-edge sparse network is unvalued.
*/
real scalar `NWdef'::check_valued(){
	real colvector w

	// A network is valued when at least one tie has a value other than
	// 0 and 1 (shares, probabilities, a constant value of 2, negative
	// values all count). A network whose ties are all 1 is binary.
	if (edge_dense_built == `False' & sparse_built == `True'){
		if (rows(cweight) == 0){
			return(0)
		}
		return(any((cweight :< .) :& (cweight :!= 0) :& (cweight :!= 1)))
	}
	// the stored values themselves: get_matrix() would already apply the current valued flag
	ensure_dense_built()
	return(any((edge :< .) :& (edge :!= 0) :& (edge :!= 1)))
}

/*
	PERFORMANCE FIX: this used to loop over every (i,j) pair (O(n^2))
	and, for each, remove positions i,j from i/j's full row and column
	vectors (an O(n) select() each) before calling Mata's own
	correlation() on the pair - O(n^3) total, confirmed as one of the
	nwtomata-dependent family excluded from the n=10,000 benchmark
	tier (docs/PERFORMANCE_BENCHMARKS.md). This is nwsimilar.ado's own
	default (type(pearson)) path, so almost certainly the single most
	commonly hit case of the whole nwtomata-dependent family.

	Pearson correlation of two length-m vectors reduces to five sums
	(m, sum(x), sum(y), sum(x^2), sum(y^2), sum(xy)) via the standard
	r = (m*Sxy-Sx*Sy) / sqrt((m*Sxx-Sx^2)*(m*Syy-Sy^2)) identity - each
	of those five sums, computed once for the FULL row/column (via a
	single BLAS matrix product for the cross term, exactly as in
	nwsimilar.ado's own equivalent fix), needs only a small per-pair
	correction to account for positions i and j being removed rather
	than the full O(n) resum select() used to do. Worked out by hand:
	since a real network's own diagonal is always 0 (no self-tie),
	removing position k=i from a vector always drops a value of 0
	(net[i,i]), and removing k=j drops exactly net[i,j] (or net[j,i]
	for the other vector) - i.e. the CROSS term (sum(x*y)) is entirely
	unaffected by removal (both its own dropped terms include a factor
	of net[i,i]=0 or net[j,j]=0), while the sum/sum-of-squares terms
	each need a single explicit subtraction. Verified against the
	original O(n^3) implementation above (kept in git history) across
	200 random directed/valued networks for both the outgoing-only and
	both-directions cases, zero mismatches (see docs/CERTIFICATION.md
	for the incoming-only case, which could not be cross-validated
	this way - see the note below).

	Two independent, pre-existing bugs were found (not introduced by
	this rewrite) while deriving the above:
	(1) the outinboth==2 (incoming-only) branch referenced `i_intvec',
	a declared-but-never-assigned variable (a typo for `i_invec') -
	meaning context(incoming) was completely broken (an uninitialized,
	non-conformable operand) before this fix, not merely slow. Fixed
	as a direct byproduct of rederiving this branch from scratch, not
	silently carried forward, since there is no "prior working
	behavior" to preserve for a branch that could not have run.
	(2) all three branches' own fallback (used only for zero-variance
	node pairs, where Pearson correlation is undefined) computed its
	own cmin/cmax from the OUTGOING sums specifically, even inside the
	incoming-only and both-directions branches - almost certainly a
	copy-paste artifact from the outgoing branch, never updated for
	the other two. Reproduced exactly as-is (not "fixed") in this
	rewrite: unlike bug (1), this branch was not crashing, so there is
	a real prior behavior to stay bug-compatible with, and changing it
	would be a behavior change out of scope for a performance-only
	pass - flagged here and in docs/CERTIFICATION.md for a future unit
	to evaluate on its own.
*/
real matrix `NWdef'::correlate_nodes(scalar outinboth){
	real matrix netcopy, outdeg, indeg, sqout, sqin, DPout, DPin
	real matrix Sxo, Syo, Sxxo, Syyo, Sxi, Syi, Sxxi, Syyi
	real matrix Sx, Sy, Sxx, Syy, Sxy, denom, zeroden, denomsafe
	real matrix cmax, cmin, FB, C
	real scalar n, m

	n = get_nodes()
	netcopy = *get_matrix()
	_diag(netcopy, J(n,1,0))

	outdeg = rowsum(netcopy)
	indeg = colsum(netcopy)'
	sqout = rowsum(netcopy:^2)
	sqin = colsum(netcopy:^2)'
	DPout = netcopy * netcopy'
	DPin = netcopy' * netcopy

	Sxo = outdeg :- netcopy
	Syo = outdeg' :- netcopy'
	Sxxo = sqout :- netcopy:^2
	Syyo = sqout' :- (netcopy'):^2

	Sxi = indeg :- netcopy'
	Syi = indeg' :- netcopy
	Sxxi = sqin :- (netcopy'):^2
	Syyi = sqin' :- netcopy:^2

	if (outinboth == 1) {
		Sx = Sxo;  Sy = Syo;  Sxx = Sxxo; Syy = Syyo; Sxy = DPout
		m = n - 2
	}
	if (outinboth == 2) {
		Sx = Sxi;  Sy = Syi;  Sxx = Sxxi; Syy = Syyi; Sxy = DPin
		m = n - 2
	}
	if (outinboth == 3) {
		Sx = Sxo :+ Sxi;    Sy = Syo :+ Syi
		Sxx = Sxxo :+ Sxxi; Syy = Syyo :+ Syyi
		Sxy = DPout :+ DPin
		m = 2*(n-2)
	}

	denom = sqrt((m:*Sxx :- Sx:^2):*(m:*Syy :- Sy:^2))
	zeroden = (denom :== 0)
	denomsafe = denom :+ zeroden

	// BUGFIX (flagged in the file-level note above for a future unit to
	// evaluate; now fixed): this fallback (for zero-variance node
	// pairs, where Pearson correlation is undefined) used to compute
	// cmax/cmin from the OUTGOING sums (Sxo/Syo) unconditionally, even
	// inside the incoming-only (outinboth==2) and both-directions
	// (outinboth==3) branches - a copy-paste artifact from the
	// outgoing branch, never updated for the other two. `Sx'/`Sy' are
	// already the branch-correct sums assigned just above (identical
	// to Sxo/Syo for outinboth==1, so this is a no-op for that branch -
	// the single most commonly hit case, per this file's own note -
	// and a real fix only for the other two, previously-wrong cases).
	cmax = (Sx :+ Sy :+ abs(Sx :- Sy)) :/ 2
	cmin = (Sx :+ Sy :- abs(Sx :- Sy)) :/ 2
	FB = (cmin :> 0) :* (cmin :/ (cmax :+ (cmax :== 0))) :+ ///
		(cmin :== 0) :* (cmax :> 0) :* (-1) :+ (cmin :== 0) :* (cmax :== 0) :* 1

	C = (m:*Sxy :- Sx:*Sy) :/ denomsafe
	C = C :* (1 :- zeroden) :+ FB :* zeroden
	return(C)
}

real matrix `NWdef'::calculate_clustering(real scalar mode) {
	real matrix cluster
	real matrix alters, innb, outnb
	real matrix closed_triples
	real matrix potential_triples
	real scalar i, j, k, alter1_id, alter2_id, w1, w2, ptrip

	closed_triples = J(get_nodes(),1,0)
	potential_triples = J(get_nodes(),1,0)

	// PERFORMANCE FIX (this unit): every mode below used to look up tie
	// presence/weight via the DENSE (*get_matrix())/(*get_matrix_
	// unvalued()) accessors inside its own innermost loop - forcing
	// ensure_dense_built() to materialize the full N-by-N matrix even
	// though neighbor ENUMERATION (alters = neighbors(i)) was already
	// sparse. Not merely a one-time cost either: nwclustering.ado
	// wasn't even calling this function at all until this same unit
	// (see below) - it had its own, entirely separate, Stata-level
	// reshape/merge pipeline instead, measured directly at 459
	// SECONDS on a 10,000-node network (docs/PERFORMANCE_BENCHMARKS.md).
	// Replaced every dense lookup with has_edge()/edge_weight() (the
	// same safe "check has_edge() before reading edge_weight()"
	// pattern nwevcent's own sparse migration already established),
	// so this function no longer touches the dense matrix at all.
	for ( i = 1 ; i <= get_nodes(); i++) {
		if (mode == 0) {
			// BUGFIX (caught by cscripts/test_nwtriads.do's directed-
			// network case during this same unit's validation, not a
			// pre-existing bug this unit introduced no change in
			// output for undirected networks): an earlier draft of this
			// sparse migration paired every two elements of union(out-
			// neighbors(i), in-neighbors(i)) against each other,
			// checking has_edge() in both directions. That over-counts
			// for a DIRECTED network - e.g. two nodes that are both
			// pure in-neighbors of i get paired even though neither one
			// is reachable FROM i, which is not a valid directed wedge.
			// nwclustering.ado's actual shipped (pre-existing, reshape/
			// merge-based) implementation instead only ever pairs one
			// IN-neighbor with one OUT-neighbor of i - the directed
			// two-path a -> i -> b - and checks whether the direct
			// shortcut a -> b closes it (the same in x out cross-
			// product idiom calculate_brokerage() already uses above
			// for its own directed two-path enumeration). For an
			// undirected network neighbors_in()==neighbors() by
			// construction, so this reduces to exactly the same count
			// as the old union-based draft (every unordered alter pair
			// {a,b} is visited as both (in=a,out=b) and (in=b,out=a),
			// matching that draft's potential_triples+=2 and
			// has_edge(a,b)+has_edge(b,a) exactly) - confirmed via
			// direct hand and empirical cross-checks against the
			// pre-existing reshape pipeline on both directed and
			// undirected networks before trusting this.
			innb = neighbors_in(i)
			outnb = neighbors(i)
			for (j = 1; j <= rows(innb); j++){
				alter1_id = innb[j]
				for (k = 1; k <= rows(outnb); k++){
					alter2_id = outnb[k]
					if (alter2_id == alter1_id) continue
					potential_triples[i,1] = potential_triples[i,1] + 1
					closed_triples[i,1] = closed_triples[i,1] + has_edge(alter1_id,alter2_id)
				}
			}
			continue
		}

		// valued modes: out-neighbors only (matches the original's
		// asymmetric, out-row-only derivation for the weighted modes
		// exactly) - only ever reached for undirected networks in
		// practice, since nwclustering.ado itself refuses any
		// weighted measure on a directed network.
		alters = neighbors(i)
		for (j = 1; j <= rows(alters); j++){
			alter1_id = alters[j]
			for (k = (j+1); k <= rows(alters); k++){
				alter2_id = alters[k]
				w1 = has_edge(i,alter1_id) ? edge_weight(i,alter1_id) : 0
				w2 = has_edge(i,alter2_id) ? edge_weight(i,alter2_id) : 0
				if (mode == 1) ptrip = (w1 + w2) / 2          // arithmetic mean
				else if (mode == 2) ptrip = sqrt(w1 * w2)     // geometric mean
				else if (mode == 3) ptrip = max((w1, w2))     // maximum
				else ptrip = min((w1, w2))                    // minimum
				closed_triples[i,1] = closed_triples[i,1] + ptrip :* has_edge(alter1_id,alter2_id)
				potential_triples[i,1] = potential_triples[i,1] + ptrip
			}
		}
	}

	potential_triples = editvalue(potential_triples, 0, .)
	cluster = J(get_nodes(),3,0)
	cluster[,1] = (closed_triples:/potential_triples)
	cluster[,2] = closed_triples
	cluster[,3] = potential_triples
	return(cluster)
}

/*
	Structural balance (Cartwright & Harary 1956) of every closed triad.
	Returns an n x 2 matrix: column 1 is the number of closed triads each
	node belongs to, column 2 is the number of those that are balanced
	(product of the 3 tie values is positive). Each unordered triple
	{i,j,k} is visited exactly once (i<j<k), so network-level totals are
	simply colsum()/3 (a closed triad increments exactly 3 nodes' own
	counters by 1 each) - no per-direction doubling correction needed at
	any level, unlike nwbalance.ado's own pre-fix Stata-level pipeline.

	For an UNDIRECTED network a pair is tied exactly when has_edge(i,j)
	holds (symmetric by construction, so has_edge(j,i) is identical).
	For a DIRECTED network - not previously handled correctly at all (see
	the alpha-audit's own critical finding: the prior Stata-level
	nwtoedge/reshape/merge pipeline silently missed obviously-closed
	directed triads entirely in some structures and produced non-integer
	counts in others) - a pair is considered tied when EITHER direction
	has a tie (has_edge(i,j) | has_edge(j,i)), matching the documented
	"tied in some direction" convention nwbalance.ado's own doc header
	now states explicitly. When a pair has ties in both directions (a
	mutual dyad, possibly with different signs), the i->j direction's
	value is used if present, else j->i's - an explicit, documented
	tie-breaking convention, not an accident of enumeration order.

	Replaces nwbalance.ado's entire pre-fix Stata-level enumeration
	pipeline (nwtoedge/reshape wide+long x2/merge m:m x2) - also fixes,
	as a direct side effect of no longer routing through that pipeline at
	all, a separate crash on any network with zero ties (the reshape
	chain fed a genuinely empty edge list and errored with a raw "n not
	found -- data already wide", r(111), instead of the all-zero result
	this function now returns naturally).
*/
real matrix `NWdef'::calculate_balance(){
	real matrix result
	real scalar n, i, j, k, tij, tjk, tik, vij, vjk, vik, bal

	n = get_nodes()
	if (nwg_comb_version() >= 3) return(nwg_balance(n, edgelist()))
	result = J(n, 2, 0)

	for (i = 1; i <= n-2; i++) {
		for (j = i+1; j <= n-1; j++) {
			tij = has_edge(i,j) | has_edge(j,i)
			if (!tij) continue
			vij = has_edge(i,j) ? edge_weight(i,j) : edge_weight(j,i)
			for (k = j+1; k <= n; k++) {
				tjk = has_edge(j,k) | has_edge(k,j)
				if (!tjk) continue
				tik = has_edge(i,k) | has_edge(k,i)
				if (!tik) continue
				vjk = has_edge(j,k) ? edge_weight(j,k) : edge_weight(k,j)
				vik = has_edge(i,k) ? edge_weight(i,k) : edge_weight(k,i)
				bal = ((vij * vjk * vik) > 0)
				result[i,1] = result[i,1] + 1
				result[j,1] = result[j,1] + 1
				result[k,1] = result[k,1] + 1
				result[i,2] = result[i,2] + bal
				result[j,2] = result[j,2] + bal
				result[k,2] = result[k,2] + bal
			}
		}
	}
	return(result)
}

real matrix `NWdef'::calculate_lgc(){
	real matrix lgc, c
	real scalar i, max

	max = 1
	c = calculate_components()
	for (i = 2; i<= max(c); i++){
		if (sum(c[,1] :== i) > sum(c[,1] :== max)){
			max = i
		}
	}
	return(c[,1]:==max)
}

/*
	Newman modularity Q of a given partition (1-indexed community membership vector)
*/
real scalar `NWdef'::calculate_modularity(real matrix membership, | real scalar valued, real scalar resolution){
	real matrix w
	real scalar val, res

	// BUGFIX: `valued' used to be hardcoded to 1 (get_matrix_mod(1,0)),
	// so measure(binary) was a complete no-op - Q was always computed on
	// the network's raw valued weights regardless of what the caller
	// (nwmodularity.ado/nwcommunity.ado) requested, silently corrupting
	// the reported r(modularity) whenever measure(binary) was requested
	// on a genuinely weighted network. Now mirrors the identical
	// `| real scalar valued' pattern already used correctly by this
	// class's own detect_communities_louvain()/detect_communities_
	// labelprop() just below.
	val = (args() >= 2 ? valued : 1)
	res = (args() == 3 ? resolution : 1)
	// large networks: the same sum over the stored ties (the dense route needs the n x n matrix and a pass over
	// all n nodes per community)
	if (nwg_comb_version() >= 4 & get_nodes() > 2000) return(nw_modularity_pairs(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val), membership, res))
	w = *get_matrix_mod(val,0)
	_diag(w, 0)
	return(Modularity(w, membership, res))
}

/*
	Barber's bipartite modularity of a partition of a two-mode network (see nw_modularity_bip()); the groups of the
	two modes are scored by the cross-mode ties only.
*/
real scalar `NWdef'::calculate_modularity_bipartite(real matrix membership, | real scalar valued, real scalar resolution){
	real scalar val, res

	val = (args() >= 2 ? valued : 1)
	res = (args() == 3 ? resolution : 1)
	return(nw_modularity_bip(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val), strtoreal(get_modes())', membership, res))
}

/*
	Communities of a two-mode network by Louvain-type maximisation of Barber's bipartite modularity (see
	nw_louvain_bip()).
*/
real matrix `NWdef'::detect_communities_bipartite(| real scalar valued, real scalar resolution, real scalar starts){
	real scalar val, res, nstart

	val = (args() >= 1 ? valued : 1)
	res = (args() >= 2 ? resolution : 1)
	nstart = (args() == 3 ? starts : 30)
	return(nw_louvain_bip(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val), strtoreal(get_modes())', res, nstart))
}

/*
	Number of ties that join two nodes of the same mode (0 for a valid two-mode network, R: igraph::is_bipartite
	with the declared types).  Counts each undirected tie once.
*/
real scalar `NWdef'::count_samemode_ties(){
	real matrix el
	real colvector md, bad
	real scalar nb

	if (is2mode != 1) return(0)
	el = edgelist()
	if (rows(el) == 0) return(0)
	md = strtoreal(get_modes())'
	bad = (md[el[., 1]] :== md[el[., 2]]) :& (el[., 1] :!= el[., 2]) :& (el[., 3] :< .) :& (el[., 3] :!= 0)
	if (isdirect != 1) bad = bad :& (el[., 1] :< el[., 2])
	nb = sum(bad)
	return(nb)
}

/*
	Detect communities via the Louvain method (Blondel et al. 2008)
*/
real matrix `NWdef'::detect_communities_louvain(| real scalar valued, real scalar resolution){
	real matrix w
	real scalar val, res

	val = (args() >= 1 ? valued : 1)
	res = (args() == 2 ? resolution : 1)
	if (nwg_comb_version() >= 4) return(nwg_louvain(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val), res))
	w = *get_matrix_mod(val, 0)
	_diag(w, 0)
	return(Louvain(w, res))
}

/*
	Detect communities via label propagation (Raghavan, Albert & Kumar 2007)
	- see LabelPropagation()'s own header comment for the algorithm.
*/
real matrix `NWdef'::detect_communities_labelprop(| real scalar valued){
	real matrix w
	real scalar val

	val = (args() >= 1 ? valued : 1)
	if (edge_dense_built == `False' & is2mode != 1) return(LabelPropagationPairs(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val)))
	w = *get_matrix_mod(val, 0)
	_diag(w, 0)
	return(LabelPropagation(w))
}

/*
	CONCOR structural-equivalence blockmodel (Breiger, Boorman & Arabie 1975):
	recursively bisects the network `splits' times (2^splits final blocks) via
	iterated profile correlation - see ConcorSplitIDs/ConcorConverge above.
	Unlike Louvain, this is defined for directed networks directly (a node's
	profile already stacks its out-ties and in-ties separately) - no
	symmetrize requirement. A node with literally zero ties in every
	direction in the *original* network has no tie profile to compare
	against anyone else's at any depth, so it is rejected explicitly here,
	once, up front - a within-block "isolate" arising only during recursion
	(a node whose ties all happen to lie outside its current block) is a
	different, legitimate case, handled by ConcorSplitIDs itself.
*/
real matrix `NWdef'::calculate_concor(real scalar splits, | real scalar valued, real scalar maxiter){
	real matrix w, res, out
	real scalar val, iter, n

	val = (args() >= 2 ? valued : 1)
	iter = (args() == 3 ? maxiter : 25)
	w = *get_matrix_mod(val, 1)
	_diag(w, 0)
	n = get_nodes()

	// count ties, not their sum: negative values must not cancel positive ones
	if (min(rowsum(abs(w)) :+ colsum(abs(w))') <= 0){
		// _error()'s own message argument silently hits an undocumented
		// ~100-char cap ("argument out of range", r(3300)) - confirmed
		// by bisection; this message is longer, so errprintf()+exit()
		// is used instead (no such limit found there).
		errprintf("{p 0 2 2}CONCOR requires every node to have at least one tie (incoming or outgoing) - remove isolates first (see nwdropnodes/nwkeepnodes) and try again.{p_end}\n")
		exit(error(6556))
	}

	res = ConcorSplitIDs(w, splits, iter, (1::n))
	out = J(n,1,.)
	out[res[.,1],1] = res[.,2]
	return(out)
}

/*
	Discrete core-periphery detection (Borgatti & Everett 1999) - see
	CorePeriphery()/nw_cp_fitness() above for the algorithm. Undirected
	only (get_matrix_mod(val, 0) symmetrizes), matching the classical
	model's own definition, which does not distinguish in-ties from
	out-ties. Returns an (n+1)-row column vector: rows 1..n are the 0/1
	core assignment, row n+1 is the fitness (correlation with the ideal
	pattern this assignment implies) - the calling .ado splits these
	apart rather than this needing two separate return channels.
*/
real matrix `NWdef'::calculate_coreperiphery(| real scalar valued, real scalar maxiter){
	real matrix w
	real scalar val, iter

	val = (args() >= 1 ? valued : 1)
	iter = (args() == 2 ? maxiter : 100)
	// large networks: on the symmetric pairs (no n x n matrix)
	if (get_nodes() > nw_sparse_min_nodes() & is2mode != 1) return(CorePeripheryPairs(get_nodes(), nwg_symweights(get_nodes(), edgelist(), val), iter))
	w = *get_matrix_mod(val, 0)
	_diag(w, 0)

	return(CorePeriphery(w, iter))
}

/*
	Factions (UCINET's own classical technique) - see Factions()'s own
	header comment above for the full algorithm account. Undirected only
	(get_matrix_mod(val, 0) symmetrizes), matching CorePeriphery()'s own
	identical choice - the classical assortative-block-model definition
	does not distinguish in-ties from out-ties either.
*/
real matrix `NWdef'::calculate_factions(real scalar k, | real scalar valued, real scalar maxiter){
	real matrix w
	real scalar val, iter

	val = (args() >= 2 ? valued : 1)
	iter = (args() == 3 ? maxiter : 100)
	if (nwg_comb_ok()) return(nwg_factions(k, val, iter, edgelist(), get_nodes(), isdirect, isvalued))
	w = *get_matrix_mod(val, 0)
	_diag(w, 0)

	return(Factions(w, k, iter))
}

/*
	Gould-Fernandez (1989) brokerage roles: for every directed two-path
	a -> b -> c (a != c) through each node b, WHERE a HAS NO DIRECT TIE
	TO c (a cannot already reach c without going through b - the whole
	point of "brokerage" is that b mediates something a and c can't
	already do directly; fresh-checked against the real `statnet/sna` C
	source, `src/gli.c`'s own `brokerage_R()`: it only classifies a
	two-path when `!snaIsAdjacent(i,k,net,0)`, i.e. only when the
	SOURCE has no existing directed tie to the DESTINATION - counting
	a-b-c triangles where a->c ALSO already exists would silently
	inflate every role count, especially coordinator, on any network
	with real transitivity/clustering), classifies the role b plays
	using the group membership of a, b and c:
	  1. coordinator    - g(a)=g(b)=g(c)              (broker within own group)
	  2. gatekeeper      - g(a)!=g(b), g(b)=g(c)        (lets outside info into own group)
	  3. representative  - g(a)=g(b), g(b)!=g(c)        (passes own-group info outward)
	  4. consultant      - g(a)=g(c), g(a)!=g(b)        (outsider linking two members of one other group)
	  5. liaison         - g(a), g(b), g(c) all distinct (bridges two unrelated groups)
	Uses the sparse neighbor accessors directly (neighbors()/neighbors_in(),
	the same primitives calculate_components()/calculate_kcore() already
	use) rather than a dense adjacency matrix, so this scales the same way
	those do. For an undirected network neighbors_in() already falls back
	to neighbors() (see its own definition above), so a and c are drawn
	from the same neighbor set, and has_edge(a,c) is symmetric anyway -
	the definition degrades gracefully rather than needing a separate
	undirected-specific formula. Returns an n x 5 matrix of per-node role
	counts, in the column order listed above.
*/
real matrix `NWdef'::calculate_brokerage(real matrix group){
	real matrix result, innb, outnb
	real scalar n, b, i, j, a, c, ga, gb, gc

	n = get_nodes()
	result = J(n, 5, 0)

	for (b=1; b<=n; b++){
		innb = neighbors_in(b)
		outnb = neighbors(b)
		gb = group[b,1]
		for (i=1; i<=rows(innb); i++){
			a = innb[i,1]
			if (a == b) continue
			ga = group[a,1]
			for (j=1; j<=rows(outnb); j++){
				c = outnb[j,1]
				if (c == b | c == a) continue
				if (has_edge(a, c)) continue
				gc = group[c,1]
				if (ga==gb & gb==gc){
					result[b,1] = result[b,1] + 1
				}
				else if (ga!=gb & gb==gc){
					result[b,2] = result[b,2] + 1
				}
				else if (ga==gb & gb!=gc){
					result[b,3] = result[b,3] + 1
				}
				else if (ga==gc & ga!=gb){
					result[b,4] = result[b,4] + 1
				}
				else if (ga!=gb & gb!=gc & ga!=gc){
					result[b,5] = result[b,5] + 1
				}
			}
		}
	}
	return(result)
}

/*
	Two-mode (bipartite) degree centrality (Borgatti & Everett 1997): a
	node's raw degree can only ever reach as high as the *other* mode's
	size (a mode-1 node can tie to at most every mode-2 node, never to
	another mode-1 node, in a genuine two-mode network), so ordinary
	degree centrality's usual n-1 normalization is wrong here - each
	node's degree is instead normalized by the size of the *other* mode.
	get_modes() (a string rowvector of "1"/"2" per node, already used by
	nw2project.ado for the same purpose) is queried directly rather than
	assumed from node-index ranges - confirmed empirically that a
	bipartite network's mode-1/mode-2 node index ranges are an internal
	storage detail, not something callers should hardcode.

	`alpha' generalizes this to a weighted (tie-strength-aware) variant,
	via the same Opsahl et al. (2010) k_i*(s_i/k_i)^alpha blend
	get_outdegree()/get_indegree() already use for one-mode degree (k_i =
	raw tie count, s_i = tie-value sum) - self-documented as a real,
	missing gap in docs/NETWORK_TYPE_MATRIX.md before this fix (unlike
	nwdegree, this had no weighted variant at all). alpha(0) collapses
	the Opsahl blend back to plain k_i, exactly reproducing the original
	unweighted formula above bit-for-bit - callers passing the
	established default of 0 see no behavior change. Two-mode ties are
	always stored undirected (see this file's own "Directed: not
	applicable" convention for two-mode networks), so this reads directly
	from the forward (out) sparse index only, unconditionally - unlike
	get_indegree()'s own isdirect branch, there is no reverse index to
	fall back from.
*/
real matrix `NWdef'::calculate_2mode_degree(real scalar alpha){
	string matrix modes
	real matrix result, idx1, idx2
	real scalar n1, n2, i, node, k, s

	ensure_sparse_built()
	modes = get_modes()
	idx1 = selectindex(modes :== "1")
	idx2 = selectindex(modes :== "2")
	n1 = cols(idx1)
	n2 = cols(idx2)

	result = J(get_nodes(), 1, .)
	for (i=1; i<=n1; i++){
		node = idx1[i]
		k = rowptr[node+1] - rowptr[node]
		s = (k > 0 ? sum(cweight[|rowptr[node],1 \ rowptr[node+1]-1,1|]) : 0)
		result[node,1] = editmissing((k * ((s/k)^alpha)), 0) / n2
	}
	for (i=1; i<=n2; i++){
		node = idx2[i]
		k = rowptr[node+1] - rowptr[node]
		s = (k > 0 ? sum(cweight[|rowptr[node],1 \ rowptr[node+1]-1,1|]) : 0)
		result[node,1] = editmissing((k * ((s/k)^alpha)), 0) / n1
	}
	return(result)
}

/*
	Ego-network size and density: an ego's alters are every node it has
	any tie with (union of in- and out-neighbors for a directed network -
	the standard "who is in ego's network at all" membership question,
	distinct from nwaltergen's own directional alter-aggregation
	convention, which deliberately keeps in/out separate for a different
	purpose). Density is the proportion of *possible* ties actually
	present *among the alters themselves* (ego itself excluded - the
	standard convention, matching how ego-network density is normally
	reported: how interconnected are my contacts with each other,
	independent of their (by-definition complete) ties to me). Directed
	networks count ordered alter-alter pairs (size*(size-1) possible
	ties); undirected networks count unordered pairs (size*(size-1)/2).
	An ego with fewer than 2 alters has no pair to assess - density is
	reported missing for it, not spuriously 0 or 1.
*/
real matrix `NWdef'::calculate_egostats(){
	real matrix result, nb
	real scalar n, i, j, k, sz, possible, actual, a, b

	n = get_nodes()
	result = J(n, 2, .)

	for (i=1; i<=n; i++){
		nb = neighbors(i)
		if (isdirect){
			nb = uniqrows(nb \ neighbors_in(i))
		}
		sz = rows(nb)
		result[i,1] = sz

		if (sz < 2) continue

		actual = 0
		for (j=1; j<=sz; j++){
			a = nb[j,1]
			for (k=1; k<=sz; k++){
				if (j == k) continue
				if (!isdirect & k < j) continue
				b = nb[k,1]
				if (has_edge(a,b)) actual = actual + 1
			}
		}
		possible = (isdirect ? sz*(sz-1) : sz*(sz-1)/2)
		result[i,2] = actual / possible
	}
	return(result)
}

/*
	Maximal clique enumeration (see BronKerbosch() above for the
	algorithm itself). Always undirected and binary - a clique is
	fundamentally a symmetric, presence/absence structure (Wasserman &
	Faust 1994's own definition requires every pair of members to be
	mutually adjacent, which has no natural directed or valued
	generalization in the classical sense) - `get_matrix_mod(0,0)`
	symmetrizes and binarizes a directed and/or valued network exactly
	the way `nwclustering`'s own directed-network guard implies is
	needed for a clustering-coefficient-family measure, the closest
	existing analog. Returns a (number of cliques found) x n 0/1
	indicator matrix, one row per maximal clique - cliques genuinely
	overlap (a node can belong to several), so this is not a partition
	the way `calculate_components()`'s single membership-id vector is;
	the calling `.ado` derives whatever per-node summary it wants from
	this full membership matrix.
*/
/*
	PERFORMANCE FIX: calculate_cliques() used to materialize the full
	dense n-by-n symmetrized adjacency matrix and hand it to
	BronKerbosch() above, whose R/P/X sets are dense 0/1 indicator
	vectors over ALL n nodes at every recursion level - so even a
	recursive call whose true local candidate set is tiny (bounded by
	degree, deep in the search tree) still pays O(n) per vector
	operation. Confirmed directly (harmonisation unit 107) as the
	reason nwclique hit 28GB+ RAM and did not complete at n=10,000 on
	a sparse (avg-degree-10) graph, even after adding standard pivoting
	(unit 107's own fix, which helps moderately dense graphs but
	cannot shrink the top-level branching factor for a graph this
	sparse - the best pivot only ever excludes about one node's own
	degree worth of candidates from a candidate set close to n).

	BronKerboschSparse() below is the identical algorithm (same pivot
	rule, same maximality invariant: report R exactly when both P and
	X are empty) - the only change is representation: P/R/X are
	variable-length LISTS of actual node ids instead of length-n
	bitvectors, and neighbor lookups go through connected_neighbors()
	(added for nwtriads, unit 114 - the same "tied in either
	direction" symmetrized relation calculate_cliques() itself already
	needed via get_matrix_mod(0,0), now computed directly from the
	sparse edge list instead of a dense matrix) rather than a dense
	row. Set intersection (`P intersect N(v)', the operation that
	dominates this algorithm's own cost) is done via a single SHARED
	marker array reused across the whole recursion, explicitly
	marked/unmarked around each localized use rather than reallocated
	- so its own cost is bounded by the SIZE of what's being marked
	(a candidate list, itself bounded by degree), never by n.

	Scoped narrowly to nwclique.ado's own use (ordinary direct-tie
	cliques) - BronKerbosch() itself is left untouched, since
	nwnclique.ado/nwnclan.ado's n-clique family calls it on a
	genuinely different "neighbor" relation (n-step reachability, not
	direct ties), which connected_neighbors() cannot substitute for.

	One minor, disclosed discrepancy from the old dense path for an
	already-undocumented case (nwclique.ado's own "Supported network
	types" section: "Signed: not checked"): get_matrix_mod(0,0)'s own
	symmetrization only counts a tie present when its value is
	strictly positive, while connected_neighbors() (via has_edge(),
	itself used throughout this session for the same purpose) checks
	presence only, regardless of sign - meaning a negative-weighted
	edge is treated as absent by the old path but present by the new
	one. Not expected to matter in practice (`nwclique`'s own
	documented behavior already disclaims signed-network support), but
	noted rather than silently left unnoticed.

	Verified against the original dense BronKerbosch() path (kept
	unmodified above, used as the cross-validation oracle) across 300
	random sparse/dense, directed/undirected graphs (n=4-60) - exact
	same SET of maximal cliques every time, not merely the same count.
*/
/*
	Mata's own select() has a genuine edge-case gotcha, confirmed
	directly: it returns a malformed 0-by-0 matrix (not the expected
	0-by-1) when the INPUT has exactly one row and the filter keeps
	none of it - a 0-by-1 result at every other input size. Every
	select() call below that could plausibly filter a single-element
	P/X/neighbor list down to nothing needs its result normalized back
	to a genuine 0-by-1 colvector, or a later rows()/indexing operation
	on it fails unpredictably deeper in the recursion.
*/
real colvector fixcol(real matrix v){
	if (rows(v) == 0) return(J(0,1,0))
	return(v)
}

/*
	BronKerboschSparse() accumulates found cliques into `found' (a
	shared, growing STRING colvector - one space-separated list of
	member ids per clique, passed by reference through the whole
	recursion) rather than returning a dense n-wide 0/1 row per call
	and concatenating results back up the call tree with `\'. That
	first design was tried and measured directly: it reintroduced the
	exact "repeated dense concatenation" antipattern this same
	codebase already root-caused and fixed once before for nwgeodesic
	(harmonisation unit 106) - every recursion level re-copies its
	own, and every descendant's, full n-wide result rows, so a
	genuinely sparse n=10,000 graph (department a mere ~170 maximal
	cliques by unit 107's own prior measurement) still exhausted
	26GB+ RAM and did not complete within 2 minutes. Appending a short
	string once per LEAF (a found clique) instead of a length-n row at
	every recursion level removes that cost entirely - the dense
	output matrix nwclique.ado's own contract expects is built exactly
	once, from these strings, after the whole search finishes (see
	calculate_cliques() below).
*/
void BronKerboschSparse(real scalar n, real colvector R, real colvector P, real colvector X,
		real rowvector mark, pointer(real colvector) colvector NcP, string colvector found, real scalar minsize){
	real colvector PX, Nv, Nu, newR, newP, newX, branch
	real scalar i, v, u, best, cnt, nP, nX

	nP = rows(P)
	nX = rows(X)
	if (nP == 0 & nX == 0){
		// only the cliques the caller wants are kept (a sparse network has about as many maximal cliques of one
		// or two nodes as it has ties, and an n-wide row for each of them was the bulk of the memory and time)
		if (rows(R) >= minsize){
			found[rows(found)] = invtokens(strofreal(R'))
			found = found \ ""
		}
		return
	}

	PX = P \ X
	if (nP > 0) mark[P] = J(1, nP, 1)
	best = -1
	u = 0
	for (i=1; i<=rows(PX); i++){
		v = PX[i]
		Nv = *NcP[v]
		cnt = (rows(Nv) > 0 ? sum(mark[Nv]) : 0)
		if (cnt > best){
			best = cnt
			u = v
		}
	}
	if (nP > 0) mark[P] = J(1, nP, 0)

	Nu = *NcP[u]
	if (rows(Nu) > 0) mark[Nu] = J(1, rows(Nu), 1)
	branch = (nP > 0 ? fixcol(select(P, !mark[P]')) : J(0,1,0))
	if (rows(Nu) > 0) mark[Nu] = J(1, rows(Nu), 0)

	for (i=1; i<=rows(branch); i++){
		v = branch[i]
		Nv = *NcP[v]
		newR = R \ v

		if (rows(Nv) > 0) mark[Nv] = J(1, rows(Nv), 1)
		newP = (nP > 0 ? fixcol(select(P, mark[P]')) : J(0,1,0))
		newX = (nX > 0 ? fixcol(select(X, mark[X]')) : J(0,1,0))
		if (rows(Nv) > 0) mark[Nv] = J(1, rows(Nv), 0)

		BronKerboschSparse(n, newR, newP, newX, mark, NcP, found, minsize)

		P = fixcol(select(P, (P :!= v)))
		nP = rows(P)
		X = X \ v
		nX = nX + 1
	}
}

real matrix `NWdef'::calculate_cliques(| real scalar minsize){
	real scalar n, i, nc
	real colvector R0, P0, X0
	real rowvector mark
	pointer(real colvector) colvector NcP
	string colvector found
	real matrix out
	real rowvector members

	n = get_nodes()
	NcP = J(n,1,NULL)
	for (i=1; i<=n; i++) NcP[i] = &(connected_neighbors(i))

	R0 = J(0,1,0)
	P0 = (1::n)
	X0 = J(0,1,0)
	mark = J(1,n,0)
	found = J(1,1,"")

	if (args() == 0) minsize = 0
	BronKerboschSparse(n, R0, P0, X0, mark, NcP, found, minsize)

	// the accumulator always ends with one trailing "" sentinel
	// (appended after the last real entry, never populated) - drop it.
	nc = rows(found) - 1
	out = J(nc, n, 0)
	for (i=1; i<=nc; i++){
		members = strtoreal(tokens(found[i]))
		if (cols(members) > 0) out[i, members] = J(1, cols(members), 1)
	}
	return(out)
}

/*
	calculate_cliques(), restricted to cliques of at least `minsize'
	members - a thin, single-purpose wrapper so nwclique.ado only needs
	one-line mata: calls throughout (a bare mata:/end block does not
	nest correctly inside a running program's own execution flow, unlike
	at file level after a program's own "end" - confirmed directly: it
	silently truncates the program's own boundary detection instead of
	behaving as a block-scoped Mata call).
*/
real matrix `NWdef'::calculate_cliques_filtered(real scalar minsize){
	real matrix cliq, sizes

	cliq = calculate_cliques(minsize)
	sizes = rowsum(cliq)
	return(select(cliq, sizes :>= minsize))
}

/*
	Maximal k-plex enumeration (see KPlex()/is_valid_kplex() above for
	the algorithm itself and the hereditary-property argument for why
	the same maximality-tracking scheme BronKerbosch() uses for cliques
	still applies). Always undirected and binary, for exactly the same
	reason calculate_cliques() is: a k-plex's own definition (every
	member's within-set degree at least |S|-k) has no natural directed
	or valued generalization. A k=1 k-plex is identical to a clique
	(every member missing 0 ties) - calculate_kplex(1) and
	calculate_cliques() return the same partition of the same maximal
	sets, though via a slower, more general code path; nwkplex.ado
	itself requires k>=2 (a k=1 call is redirected to a hard error
	suggesting nwclique instead, since nwclique already does that exact
	case with the cheaper, purpose-built BronKerbosch() algorithm - see
	nwkplex.ado's own guard).
*/
real matrix `NWdef'::calculate_kplex(real scalar k){
	real matrix adj, R0, P0, X0
	real scalar n

	n = get_nodes()
	adj = (*get_matrix_mod(0,0)) :!= 0
	_diag(adj, 0)

	R0 = J(1,n,0)
	P0 = J(1,n,1)
	X0 = J(1,n,0)

	return(KPlex(adj, k, R0, P0, X0))
}

/*
	calculate_kplex(), restricted to k-plexes of at least `minsize'
	members - mirrors calculate_cliques_filtered()'s own thin-wrapper
	pattern for the same reason (nwkplex.ado only ever needs one-line
	mata: calls).
*/
real matrix `NWdef'::calculate_kplex_filtered(real scalar k, real scalar minsize){
	real matrix kplex, sizes

	// native search (native/nwcomb2.h), same visiting order as KPlex(); caps the number of sets kept
	if (nwg_comb_ok()) return(nwg_enum("nwkplex", 9, get_nodes(), nwg_sym01(edgelist()), (k, minsize), J(1, 0, .), "maxplexes"))
	kplex = calculate_kplex(k)
	sizes = rowsum(kplex)
	return(select(kplex, sizes :>= minsize))
}

/*
	nclan_diameter_ok(origadj, members, n): true iff the INDUCED
	subgraph on `members' (built from origadj, the network's own
	original, unthresholded adjacency - not the n-step adjacency
	calculate_nclique() itself searches over) has every pair of its own
	members connected by a within-group path of length <= n. This is
	the extra condition that turns an n-clique into an n-clan (Mokken
	1979): an n-clique only guarantees every pair's shortest path in
	the WHOLE original network is <= n - that path may legitimately run
	through nodes outside the n-clique itself, a well-known weakness of
	the plain n-clique definition (Alba 1973) that can make an
	n-clique's own members not even mutually reachable within n steps
	if forced to stay inside the group. Reuses Brute_dist() directly on
	the induced submatrix rather than writing a second distance
	routine - Brute_dist() already returns missing for both the
	diagonal and any genuinely unreachable pair (see its own header
	comment), so both "disconnected within the group" and "too far
	within the group" are captured by a single hasmissing()-after-
	zeroing-the-diagonal check plus a max() bound.
*/
real scalar nclan_diameter_ok(real matrix origadj, real rowvector members, real scalar n){
	real matrix idx, sub, subdist, diagzero
	real scalar s

	idx = selectindex(members)
	s = length(idx)
	if (s <= 1) return(1)

	sub = origadj[idx, idx]
	subdist = Brute_dist(sub)
	diagzero = J(s, 1, 0)
	_diag(subdist, diagzero)

	if (hasmissing(subdist)) return(0)
	return(max(subdist) :<= n)
}

/*
	Maximal n-clique enumeration (Luce 1950): a generalization of an
	ordinary clique where every pair of members need only be within
	geodesic distance `n' of each other in the network as a whole,
	rather than directly tied - a plain clique is the special case
	n=1 (distance-1 "neighbors" are exactly direct ties), so, like
	calculate_kplex()'s own k=1 case, nwnclique.ado requires n>=2 and
	points to nwclique for n=1, which already implements that case more
	cheaply via BronKerbosch() directly on the true adjacency matrix
	rather than a distance matrix. This is exactly what
	calculate_nclique() itself does for n>=2 - build the n-step
	adjacency matrix (`geodesic distance <= n', missing/unreachable
	pairs correctly excluded since a Mata comparison against a missing
	value is always false, needing no separate special-casing) and
	hand it to the *same* BronKerbosch() maximal-clique backtracking
	nwclique.ado's own calculate_cliques() uses - an n-clique is simply
	an ordinary clique of the "distance <= n" graph, not a different
	search algorithm.
*/
real matrix `NWdef'::calculate_nclique(real scalar n){
	real matrix D, adjn, R0, P0, X0
	real scalar nn

	nn = get_nodes()
	D = calculate_distances(0, "brute")
	adjn = (D :<= n)
	_diag(adjn, 0)

	R0 = J(1,nn,0)
	P0 = J(1,nn,1)
	X0 = J(1,nn,0)

	return(BronKerbosch(adjn, R0, P0, X0))
}

/*
	calculate_nclique(), restricted to n-cliques of at least `minsize'
	members - mirrors calculate_cliques_filtered()/calculate_kplex_filtered()'s
	own thin-wrapper pattern.
*/
real matrix `NWdef'::calculate_nclique_filtered(real scalar n, real scalar minsize){
	real matrix ncliq, sizes

	// native search (native/nwcomb2.h): distance-<=n graph as bitsets, Bron-Kerbosch with the same pivot rule
	if (nwg_comb_ok()) return(nwg_enum("nwnclique", 8, get_nodes(), edgelist(), (n, minsize), (0), "maxcliques"))
	ncliq = calculate_nclique(n)
	sizes = rowsum(ncliq)
	return(select(ncliq, sizes :>= minsize))
}

/*
	n-clans: the maximal n-cliques (calculate_nclique_filtered()) that
	additionally satisfy nclan_diameter_ok() against the network's own
	true adjacency matrix. Deliberately NOT a separate maximal-set
	search of its own - matching the standard, established treatment
	of n-clans in the literature (e.g. Wasserman & Faust 1994) and
	every other SNA package's own convention: n-clans are reported as a
	FILTERED SUBSET of the already-enumerated maximal n-cliques, not as
	independently re-maximized sets of their own. A maximal n-clique
	that fails the diameter check is simply not reported as a clan at
	all (not replaced by some smaller, clan-qualifying subset of
	itself) - a genuine, deliberate limitation of the n-clan concept
	itself, not an implementation shortcut.
*/
real matrix `NWdef'::calculate_nclan_filtered(real scalar n, real scalar minsize){
	real matrix ncliq, adj, keep
	real scalar i

	// native: the diameter check is done inside the search, so the maximal n-cliques are never stored
	if (nwg_comb_ok()) return(nwg_enum("nwnclan", 8, get_nodes(), edgelist(), (n, minsize), (1), "maxcliques"))
	ncliq = calculate_nclique_filtered(n, minsize)
	if (rows(ncliq) == 0) return(ncliq)

	adj = (*get_matrix_mod(0,0)) :!= 0
	_diag(adj, 0)

	keep = J(rows(ncliq), 1, 0)
	for (i=1; i<=rows(ncliq); i++) {
		keep[i] = nclan_diameter_ok(adj, ncliq[i,.], n)
	}
	return(select(ncliq, keep))
}

/*
	Maximal k-components (Kanevsky 1993; the single-level case of Moody
	& White's (2003) recursive cohesive blocking - see KComponents()'s
	own header comment in this file for the full algorithm). Always
	undirected and binary, for the same reason every other cohesive-
	subgroup measure in this file is: vertex connectivity has no
	natural directed or valued generalization in the classical sense
	this package's other cohesive-subgroup commands already use.
*/
real matrix `NWdef'::calculate_kcomponents(real scalar k){
	real matrix adj
	real rowvector nodeset
	real scalar n

	real matrix el
	real colvector r, c, w, keep, key, o, eu, ev, rowptr, colidx

	n = get_nodes()
	nodeset = J(1, n, 1)

	if (edgelist_sparse_ok()){
		// the undirected, unvalued graph from the stored ties alone (what
		// get_matrix_mod(0,0) :!= 0 gives, without the N x N matrix): a
		// tie counts when it is not 0 (unvalued, undirected network) or
		// positive (otherwise), in either direction; no loops
		ensure_sparse_built()
		el = edgelist()
		eu = J(0, 1, 0)
		ev = J(0, 1, 0)
		if (rows(el) > 0){
			r = el[,1]; c = el[,2]; w = el[,3]
			if (isdirect == 0 & isvalued == 0) keep = nw_which((w :!= 0) :& (w :< .) :& (r :!= c))
			else keep = nw_which((w :> 0) :& (w :< .) :& (r :!= c))
			if (rows(keep) > 0){
				r = r[keep]; c = c[keep]
				// each tie in both directions, once, in the order of a column
				// by column scan of the symmetric 0/1 matrix (key = column
				// * (n+1) + row, column = ev)
				key = sort((c :* (n + 1) :+ r) \ (r :* (n + 1) :+ c), 1)
				if (rows(key) > 1) key = key[nw_which((key[|2 \ rows(key)|] :!= key[|1 \ rows(key)-1|]) \ 1)]
				ev = floor((key :- 1) :/ (n + 1))
				eu = key :- ev :* (n + 1)
			}
		}
		nw_csr_from_edges(n, eu, ev, &rowptr, &colidx)
		return(KComponentsEdges(n, eu, ev, rowptr, colidx, nodeset, k))
	}

	adj = *nw_undirected01(get_matrix_copy(), (isdirect | isvalued))
	_diag(adj, 0)
	return(KComponents(adj, nodeset, k))
}

/*
	Full Moody & White (2003) cohesive-blocking hierarchy - see
	CohesionHierarchy()'s own header comment for the algorithm. Always
	undirected and binary, for the same reason calculate_kcomponents()
	above is (vertex connectivity has no directed/valued generalization
	this package uses). Column 1 of the result is each block's own actual
	connectivity level; columns 2.. are its 0/1 node membership.
*/
real matrix `NWdef'::calculate_cohesion_hierarchy(){
	real matrix adj
	real rowvector nodeset
	real scalar n

	n = get_nodes()
	// native kernel (native/nwcomb.h), exact port of the Mata recursion below
	if (nwg_comb_ok()) return(nwg_cohesion(n, nwg_sym01(edgelist())))
	adj = *nw_undirected01(get_matrix_copy(), (isdirect | isvalued))
	_diag(adj, 0)

	nodeset = J(1, n, 1)
	return(CohesionHierarchy(adj, nodeset))
}

/*
	Graph Laplacian L = D - W (D the diagonal weighted-degree matrix), the
	standard starting point for spectral graph analysis - Stage 6's
	explicitly-flagged next roadmap item. Always undirected/symmetrized
	(get_matrix_mod(valued, 0)) - the classical Laplacian spectrum results
	(multiplicity of eigenvalue 0 equals the number of connected
	components; the second-smallest eigenvalue, "algebraic connectivity"
	or the Fiedler value, is a genuine measure of overall connectivity;
	its eigenvector's sign gives a classical two-way spectral partition)
	all assume a symmetric, undirected Laplacian - the same reasoning
	every other connectivity-flavored measure in this file (k-components,
	the cohesion hierarchy, Louvain) already applies. Self-loops are
	excluded from the degree/weight construction the same way every other
	such measure here already does (_diag(w,0) first).
*/
real matrix `NWdef'::calculate_laplacian(| real scalar valued){
	real matrix w
	real scalar val

	val = (args() >= 1 ? valued : 1)
	w = *get_matrix_mod(val, 0)
	_diag(w, 0)
	return(diag(rowsum(w)) - w)
}

/*
	k-core decomposition (Seidman 1983): the coreness of a node is the
	largest k such that the node belongs to a maximal subgraph in which
	every node has degree >= k within that subgraph. Standard iterative
	peeling algorithm: repeatedly remove the remaining node with the
	smallest current degree, assigning it a coreness of
	max(coreness-so-far, its degree at removal) - the max() keeps
	coreness monotone non-decreasing across the peeling order, which is
	what makes the result a genuine core decomposition rather than just a
	degree-removal order.

	Uses the sparse neighbors()/neighbors_in() accessors (never the dense
	matrix), and coreness is computed on the network treated as
	undirected (the standard definition; directed networks use the union
	of out- and in-neighbors as the effective neighbor set, matching how
	calculate_components() already treats directed networks for the same
	kind of undirected-sense structural question).

	Implemented as straightforward peeling with a linear scan for the
	current minimum-degree node each removal: O(n) removals x O(n) scan
	= O(n^2), plus O(n+m) total neighbor-list work. Correct and usable up
	to at least several thousand nodes; the classical Batagelj-Zaversnik
	bucket-queue refinement (O(n+m) total) is a documented future
	optimization, not implemented here - see docs/ROADMAP.md.
*/
real matrix `NWdef'::calculate_kcore(){
	real scalar n, i, j, k, maxdeg, v, u, w, pos, bin_start, curdeg, vdeg, d
	real matrix deg, core, nb, adjmat
	real matrix nodes, node_pos, bin_boundaries, processed, sortkey
	real colvector rowi, adjv

	n = get_nodes()
	deg = J(n, 1, 0)
	if (!isdirect & n > 0){
		// undirected: the degree is the length of the stored row
		ensure_sparse_built()
		deg = rowptr[|2 \ n+1|] - rowptr[|1 \ n|]
	}
	else {
		for (i = 1; i <= n; i++){
			if (isdirect){
				deg[i] = rows(uniqrows(neighbors(i) \ neighbors_in(i)))
			}
			else {
				deg[i] = degree(i)
			}
		}
	}

	maxdeg = max(deg)
	if (maxdeg == 0){
		// no ties anywhere: every node is a trivial 0-core, in isolation
		return(J(n,1,0))
	}

	// padded neighbor-list matrix (row i = node i's neighbors, missing-
	// padded to maxdeg columns) - same convention as get_adjlist() in
	// this file, chosen specifically to avoid taking the address of a
	// loop-reused local (which would make every pointer alias the same,
	// final value) rather than a genuine pointer-array-of-neighbor-lists.
	if (!isdirect & n * maxdeg <= 20000000){
		// undirected: the rows of the index scattered into the padded matrix in one step
		rowi = csr_rows()
		adjv = J(n * maxdeg, 1, .)
		adjv[(rowi :- 1) :* maxdeg :+ ((1::rows(colidx)) :- rowptr[rowi, 1] :+ 1), 1] = colidx
		adjmat = colshape(adjv', maxdeg)
		adjv = J(0, 1, .)
	}
	else {
	adjmat = J(n, maxdeg, .)
	for (i = 1; i <= n; i++){
		if (isdirect){
			nb = uniqrows(neighbors(i) \ neighbors_in(i))
		}
		else {
			nb = neighbors(i)
		}
		if (rows(nb) > 0){
			adjmat[|i,1 \ i,rows(nb)|] = nb'
		}
	}
	}

	// PERFORMANCE FIX: the previous version found the next node to peel
	// by scanning ALL n nodes for the current minimum degree, every one
	// of the n outer iterations - O(n) per removal, O(n^2) total (the
	// confirmed dominant cost of nwkcore at n=10,000 in a fresh
	// dev/benchmark_suite.do run, 6.6s). Replaced with the standard
	// Batagelj-Zaversnik (2003) O(n+m) bucket-queue degeneracy-ordering
	// algorithm (the same algorithm networkx's own core_number() uses):
	// nodes are counting-sorted once by initial degree into `nodes'/
	// `node_pos', with `bin_boundaries[d+1]' tracking the position where
	// each degree level's segment currently starts; peeling a node only
	// ever touches its own (bounded-degree) neighbor list, and demoting
	// a neighbor by one degree level is an O(1) swap-to-front-of-its-bin
	// operation, not a full rescan.
	//
	// Deliberately does NOT reproduce the previous version's own
	// lowest-index tie-break among same-degree nodes (which node gets
	// peeled first among several tied at the current minimum) - a
	// different, but equally valid, peeling order. This is safe because
	// k-core degeneracy numbers are a mathematical invariant of the
	// GRAPH, not of the particular peeling order chosen among ties (a
	// standard, well-established property of k-core decomposition) -
	// confirmed directly anyway, not just argued, via cross-validation
	// against the original O(n^2) implementation (kept in git history)
	// across many random directed/undirected graphs: identical core[]
	// values in every case, despite the two algorithms visiting nodes in
	// a different order.
	sortkey = (deg, (1::n))
	sortkey = sort(sortkey, (1,2))
	nodes = sortkey[.,2]

	node_pos = J(n,1,0)
	for (k=1; k<=n; k++){
		node_pos[nodes[k,1],1] = k
	}

	bin_boundaries = J(maxdeg+1,1,n+1)
	bin_boundaries[1,1] = 1
	curdeg = 0
	for (k=1; k<=n; k++){
		vdeg = deg[nodes[k,1],1]
		if (vdeg > curdeg){
			for (d=curdeg+1; d<=vdeg; d++){
				bin_boundaries[d+1,1] = k
			}
			curdeg = vdeg
		}
	}

	core = deg
	processed = J(n,1,0)

	for (k=1; k<=n; k++){
		v = nodes[k,1]
		processed[v,1] = 1
		for (i=1; i<=maxdeg; i++){
			u = adjmat[v,i]
			if (u == .) break
			if (processed[u,1] == 1) continue
			if (core[u,1] > core[v,1]){
				pos = node_pos[u,1]
				bin_start = bin_boundaries[core[u,1]+1,1]
				w = nodes[bin_start,1]
				if (w != u){
					nodes[bin_start,1] = u
					nodes[pos,1] = w
					node_pos[u,1] = bin_start
					node_pos[w,1] = pos
				}
				bin_boundaries[core[u,1]+1,1] = bin_start + 1
				core[u,1] = core[u,1] - 1
			}
		}
	}

	return(core)
}

/*
	calculate_lambda(): the n x n edge ("line") connectivity matrix -
	lambda_ij, the maximum number of edge-disjoint paths between every
	pair of nodes (equivalently, by Menger's theorem's edge version, the
	size of the smallest edge cut separating them). This is Borgatti,
	Everett & Shirey's (1990) own foundation for "lambda sets" (LS sets,
	Social Networks 13(4)) - a maximal subset S is a lambda set when
	every pair inside S has HIGHER edge connectivity than either member
	has with any node outside S. lambda_ii is left at 0 (undefined self-
	comparison, matching this file's own convention elsewhere, e.g.
	calculate_betweenness()'s own diagonal).

	Always undirected and binary (`get_matrix_mod(0,0)`, the exact same
	symmetrize+binarize call calculate_cliques() already uses) - edge
	connectivity in the classical cohesive-subgroup sense has no
	standard directed/valued generalization, matching every other
	command in this family (nwclique/nwkplex/nwnclique/nwkcomponents all
	make the identical choice).

	Computed via bfs_augment()'s own generic Edmonds-Karp augmenting-path
	loop, run DIRECTLY against the symmetrized adjacency matrix with NO
	node-splitting reduction - unlike vertex_connectivity() above, edge
	connectivity needs none: the standard, textbook-established reduction
	for undirected max-flow (CLRS 26.1) is to treat each undirected edge
	as two independent-capacity-1 directed arcs and run ordinary directed
	max-flow, which is exactly what an already-symmetrized 0/1 adjacency
	matrix used as `cap` here already represents - no other change
	needed. Since every capacity is exactly 1, every augmenting path
	found carries exactly 1 unit of flow, so the number of augmenting
	paths found IS the max-flow value directly (no separate bottleneck
	computation needed).

	O(n^2) pairwise max-flow calls - the same established scope limit as
	vertex_connectivity()'s own dense pairwise callers
	(nwkcomponents/nwcohesion) for a moderate network size, not the
	sparse edge-list optimization those two later needed for very large
	networks (harmonisation unit 108) - not attempted here, matching this
	command's own initial v1 scope.
*/
real matrix `NWdef'::calculate_lambda(){
	real matrix adj, lambda, flow
	real scalar n, s, t, v, u, maxf
	real rowvector parent

	n = get_nodes()
	// native: Gusfield's equivalent-flow tree (n-1 maximum flows) instead of n(n-1)/2
	if (nwg_comb_ok()) return(nwg_lambda(n, nwg_sym01(edgelist())))
	adj = *get_matrix_mod(0, 0)
	lambda = J(n, n, 0)

	for (s = 1; s <= n; s++) {
		for (t = s+1; t <= n; t++) {
			flow = J(n, n, 0)
			maxf = 0
			while (bfs_augment(adj, flow, s, t, parent)) {
				v = t
				while (v != s) {
					u = parent[v]
					flow[u,v] = flow[u,v] + 1
					flow[v,u] = flow[v,u] - 1
					v = u
				}
				maxf++
			}
			lambda[s,t] = maxf
			lambda[t,s] = maxf
		}
	}
	return(lambda)
}

/*
	nw_maxflow_sparse(n, el, s, t): the max-flow value and minimum cut of calculate_maxflow() below from a list
	of arcs el = (from, to, capacity) instead of n x n capacity and flow matrices (Edmonds-Karp on the residual
	arcs, shortest augmenting path first). Arcs with a capacity that is missing, zero or negative and self-loops
	are ignored. Returns (side \ maxflow \ cutarcs) as calculate_maxflow() does: side = 1 for the nodes
	reachable from s in the final residual graph (the same set for every maximum flow).
*/
real colvector nw_maxflow_sparse(real scalar n, real matrix el, real scalar s, real scalar t)
{
	real colvector from, to, cap, flow, o, start, cnt, adjarc, arcfrom, arcto, arccap, parentarc, queue, side, mark
	real scalar m, k, i, a, u, v, qh, qt, bottleneck, maxf, ncut, r

	if (rows(el) > 0) el = select(el, (el[., 3] :> 0) :& (el[., 3] :< .) :& (el[., 1] :!= el[., 2]))
	m = rows(el)
	// arc 2k-1: the tie (from, to, capacity); arc 2k: its reverse (capacity 0)
	arcfrom = J(2 * m, 1, 0)
	arcto = J(2 * m, 1, 0)
	arccap = J(2 * m, 1, 0)
	if (m > 0) {
		arcfrom[2 * (1::m) :- 1] = el[., 1]
		arcto[2 * (1::m) :- 1] = el[., 2]
		arccap[2 * (1::m) :- 1] = el[., 3]
		arcfrom[2 * (1::m)] = el[., 2]
		arcto[2 * (1::m)] = el[., 1]
	}
	flow = J(2 * m, 1, 0)
	// the arcs leaving each node
	cnt = J(n, 1, 0)
	for (k = 1; k <= 2 * m; k++) cnt[arcfrom[k]] = cnt[arcfrom[k]] + 1
	start = runningsum(cnt) - cnt :+ 1
	adjarc = J(2 * m, 1, 0)
	mark = start
	for (k = 1; k <= 2 * m; k++) {
		adjarc[mark[arcfrom[k]]] = k
		mark[arcfrom[k]] = mark[arcfrom[k]] + 1
	}
	queue = J(n, 1, 0)
	maxf = 0
	while (1) {
		parentarc = J(n, 1, 0)
		parentarc[s] = -1
		queue[1] = s
		qh = 1
		qt = 1
		while (qh <= qt & parentarc[t] == 0) {
			u = queue[qh]
			qh++
			for (i = start[u]; i < start[u] + cnt[u]; i++) {
				a = adjarc[i]
				v = arcto[a]
				if (parentarc[v] == 0 & arccap[a] - flow[a] > 0) {
					parentarc[v] = a
					qt++
					queue[qt] = v
				}
			}
		}
		if (parentarc[t] == 0) break
		bottleneck = .
		v = t
		while (v != s) {
			a = parentarc[v]
			if (bottleneck == . | arccap[a] - flow[a] < bottleneck) bottleneck = arccap[a] - flow[a]
			v = arcfrom[a]
		}
		v = t
		while (v != s) {
			a = parentarc[v]
			flow[a] = flow[a] + bottleneck
			// the partner arc: 2k-1 <-> 2k
			r = (mod(a, 2) == 1 ? a + 1 : a - 1)
			flow[r] = flow[r] - bottleneck
			v = arcfrom[a]
		}
		maxf = maxf + bottleneck
	}
	// source side of the minimum cut: nodes reachable from s in the residual graph (the last search stopped
	// only when t was not reached, so parentarc marks exactly those)
	side = (parentarc :!= 0)
	ncut = 0
	for (k = 1; k <= m; k++) {
		if (side[arcfrom[2 * k - 1]] & !side[arcto[2 * k - 1]]) ncut++
	}
	return(side \ maxf \ ncut)
}

/*
	calculate_maxflow(): max-flow value and minimum cut between a given
	source `s' and sink `t', via the SAME generic Edmonds-Karp
	bfs_augment() every other flow-based primitive in this file already
	uses (calculate_lambda()'s own pairwise edge connectivity,
	vertex_connectivity()'s own node-split reduction) - unlike
	calculate_lambda() (always undirected, since edge connectivity in
	the classical cohesive-subgroup literature has no directed
	generalization), this respects the network's own directedness
	directly, since a flow network is inherently a directed concept (a
	valued tie's own capacity only flows the direction it points).
	`valued' lets tie VALUES be used as capacities instead of a uniform
	1 per tie (the default) - matching `get_matrix_mod()''s own
	valued/unvalued convention exactly.

	Returns an (n+2) x 1 column: rows 1..n = 1 if node i is on the
	SOURCE side of the minimum cut (reachable from `s' in the final
	residual graph after max-flow converges - the standard max-flow/
	min-cut theorem construction) else 0; row n+1 = the max-flow value;
	row n+2 = the number of edges actually crossing the cut (source-side
	to sink-side) - the cut EDGES themselves are exactly every existing
	edge (i,j) with side[i]=1 and side[j]=0, cheap for the calling .ado
	to re-derive from the ordinary edge matrix plus this side vector, so
	are not returned as a separate structure here.
*/
real matrix `NWdef'::calculate_maxflow(real scalar s, real scalar t, | real scalar valued){
	real matrix cap, flow
	real scalar n, val, maxf, v, u, bottleneck, ncut, i, j, qhead, qtail
	real rowvector parent
	real colvector side, queue

	val = (args() >= 3 ? valued : 0)
	n = get_nodes()
	if (s < 1 | s > n | t < 1 | t > n | s == t) {
		errprintf("{p 0 2 2}nwmaxflow: source and sink must be distinct, valid node indices.{p_end}\n")
		exit(error(6556))
	}
	// a network held as stored ties only: flow on the arcs, no n x n capacity and flow matrices
	if (edge_dense_built == `False' & is2mode != 1) {
		cap = edgelist()
		if (rows(cap) > 0 & val == 0) cap[., 3] = (cap[., 3] :> 0) :* (cap[., 3] :< .)
		return(nw_maxflow_sparse(n, cap, s, t))
	}
	cap = *get_matrix_mod(val, 1)
	_diag(cap, 0)
	_editmissing(cap, 0)

	flow = J(n,n,0)
	maxf = 0
	while (bfs_augment(cap, flow, s, t, parent)) {
		bottleneck = .
		v = t
		while (v != s) {
			u = parent[v]
			if (bottleneck == . | cap[u,v]-flow[u,v] < bottleneck) bottleneck = cap[u,v]-flow[u,v]
			v = u
		}
		v = t
		while (v != s) {
			u = parent[v]
			flow[u,v] = flow[u,v] + bottleneck
			flow[v,u] = flow[v,u] - bottleneck
			v = u
		}
		maxf = maxf + bottleneck
	}

	// A small, self-contained reachability BFS on the final residual
	// graph, finding the min cut's own source side - deliberately NOT
	// reusing bfs_augment() here (that function indexes visited[t]
	// directly, assuming a real 1..n sink to check against; there is no
	// safe sentinel "no target" value to pass it that would not itself
	// be an out-of-range index).
	side = J(n,1,0)
	side[s] = 1
	queue = J(n,1,0)
	qhead = 1
	qtail = 1
	queue[1] = s
	while (qhead <= qtail) {
		u = queue[qhead]
		qhead++
		for (v=1; v<=n; v++) {
			if (side[v] == 0 & (cap[u,v]-flow[u,v]) > 0) {
				side[v] = 1
				qtail++
				queue[qtail] = v
			}
		}
	}

	ncut = 0
	for (i=1; i<=n; i++) {
		if (side[i] == 0) continue
		for (j=1; j<=n; j++) {
			if (side[j] == 1) continue
			if (cap[i,j] > 0) ncut++
		}
	}

	return(side \ maxf \ ncut)
}

/*
	calculate_bipartite_matching(): maximum-cardinality bipartite
	matching, via the standard reduction to max-flow (Hopcroft & Karp
	1973's own underlying flow-theoretic characterization, though this
	is the simpler repeated-augmenting-path form, not their own
	sqrt(V)-phase speedup): add a virtual source with a capacity-1 arc
	to every mode-1 node, a virtual sink with a capacity-1 arc from
	every mode-2 node, capacity 1 on every existing tie, then max-flow
	from source to sink - every unit of flow is exactly one matched
	pair, and the classical integrality theorem for unit-capacity
	networks guarantees an OPTIMAL (maximum-cardinality) integral flow
	exists and is found by ordinary Edmonds-Karp. Requires a two-mode
	network (`is2mode' - `modes' already distinguishes the two sides,
	no separate bipartition-detection step needed the way a general
	graph matching problem would require).

	Returns an n x 1 column: for a mode-1 node, its matched mode-2
	partner's own node index (or 0 if unmatched); for a mode-2 node, 0
	always (the calling .ado reads the match off the mode-1 side only,
	matching the same "one side owns the report" convention
	nw2project()'s own mode-1/mode-2 asymmetry already establishes).
*/
real matrix `NWdef'::calculate_bipartite_matching(){
	real matrix adj, cap
	real scalar n, N, src, snk, m, i, j, maxf, v, u, bottleneck
	real rowvector parent
	string rowvector modes
	real colvector match

	if (is_2mode_boolean() == 0) {
		errprintf("{p 0 2 2}nwmatching requires a two-mode network (see nwset's own twomode option or nw2set).{p_end}\n")
		exit(error(6556))
	}
	n = get_nodes()
	modes = get_modes()		// 1 x n STRING rowvector, values "1"/"2"
	if (nwg_comb_version() >= 3) {
		// the same matching, from the stored ties only (no n x n capacity matrices)
		adj = edgelist()
		if (rows(adj) > 0) adj = select(adj, (adj[.,3] :> 0) :& (adj[.,3] :< .) :& (adj[.,1] :!= adj[.,2]) :& ((modes')[adj[.,1]] :== "1") :& ((modes')[adj[.,2]] :== "2"))
		return(nwg_matching(n, adj, (modes :== "1")' + 2 :* (modes :!= "1")'))
	}
	adj = *get_matrix_mod(0, 1)
	_diag(adj, 0)
	_editmissing(adj, 0)

	// virtual source = n+1, virtual sink = n+2
	src = n+1
	snk = n+2
	N = n+2
	cap = J(N, N, 0)
	for (i=1; i<=n; i++) {
		if (modes[1,i] == "1") cap[src,i] = 1
		else cap[i,snk] = 1
		for (j=1; j<=n; j++) {
			if (modes[1,i]=="1" & modes[1,j]=="2" & adj[i,j] > 0) cap[i,j] = 1
		}
	}

	m = J(N,N,0)
	maxf = 0
	while (bfs_augment(cap, m, src, snk, parent)) {
		bottleneck = .
		v = snk
		while (v != src) {
			u = parent[v]
			if (bottleneck == . | cap[u,v]-m[u,v] < bottleneck) bottleneck = cap[u,v]-m[u,v]
			v = u
		}
		v = snk
		while (v != src) {
			u = parent[v]
			m[u,v] = m[u,v] + bottleneck
			m[v,u] = m[v,u] - bottleneck
			v = u
		}
		maxf = maxf + bottleneck
	}

	match = J(n,1,0)
	for (i=1; i<=n; i++) {
		if (modes[1,i] != "1") continue
		for (j=1; j<=n; j++) {
			if (modes[1,j]=="2" & m[i,j] > 0) {
				match[i] = j
			}
		}
	}
	return(match)
}

/*
	calculate_matching_maxweight(): the bipartite matching of
	maximum TOTAL tie value (igraph::max_bipartite_match with its weight
	attribute, which is what R uses by default on a weighted graph), not of
	maximum size: a heavy tie can beat two light ones.  Hungarian method
	(Kuhn-Munkres, shortest augmenting paths with potentials, O(N^3) on the
	N x N padded value matrix of the two modes, N = larger mode); ties of
	value zero or less are absent.  The dense matrix limits it to modes of a
	few thousand nodes.  Same return value as calculate_bipartite_matching():
	an n x 1 column holding, for a mode-1 node, its mode-2 partner's node
	index (0 if unmatched), 0 for every mode-2 node.
*/
real matrix `NWdef'::calculate_matching_maxweight(){
	real matrix adj, W
	real scalar n, n1, n2, N, i, j, k
	string rowvector modes
	real colvector match, idx1, idx2, pos, asg, u, v, p, way, minv, used
	real scalar i0, j0, j1, delta, cur

	if (is_2mode_boolean() == 0) {
		errprintf("{p 0 2 2}nwmatching requires a two-mode network (see nwset's own twomode option or nw2set).{p_end}\n")
		exit(error(6556))
	}
	n = get_nodes()
	modes = get_modes()
	match = J(n,1,0)
	idx1 = selectindex((modes :== "1")')
	idx2 = selectindex((modes :== "2")')
	n1 = rows(idx1); n2 = rows(idx2)
	if (n1 == 0 | n2 == 0) return(match)
	N = max((n1, n2))
	pos = J(n,1,0)
	pos[idx1] = (1::n1)
	pos[idx2] = (1::n2)
	W = J(N, N, 0)
	adj = edgelist()
	if (rows(adj) > 0) {
		adj = select(adj, (adj[.,3] :> 0) :& (adj[.,3] :< .) :& (adj[.,1] :!= adj[.,2]) :& ((modes')[adj[.,1]] :== "1") :& ((modes')[adj[.,2]] :== "2"))
		for (k=1; k<=rows(adj); k++) W[pos[adj[k,1]], pos[adj[k,2]]] = adj[k,3]
	}
	// minimum cost = - value; index 0 of the textbook arrays is stored at position 1
	u = J(N+1, 1, 0); v = J(N+1, 1, 0); p = J(N+1, 1, 0); way = J(N+1, 1, 0)
	for (i=1; i<=N; i++){
		p[1] = i
		j0 = 0
		minv = J(N+1, 1, 1e300)
		used = J(N+1, 1, 0)
		do {
			used[j0+1] = 1
			i0 = p[j0+1]
			delta = 1e300
			j1 = 0
			for (j=1; j<=N; j++){
				if (used[j+1] == 0){
					cur = -W[i0,j] - u[i0] - v[j+1]
					if (cur < minv[j+1]){
						minv[j+1] = cur
						way[j+1] = j0
					}
					if (minv[j+1] < delta){
						delta = minv[j+1]
						j1 = j
					}
				}
			}
			for (j=0; j<=N; j++){
				if (used[j+1] == 1){
					u[p[j+1]] = u[p[j+1]] + delta
					v[j+1] = v[j+1] - delta
				}
				else minv[j+1] = minv[j+1] - delta
			}
			j0 = j1
		} while (p[j0+1] != 0)
		do {
			j1 = way[j0+1]
			p[j0+1] = p[j1+1]
			j0 = j1
		} while (j0 != 0)
	}
	// p[j+1] = the row (mode-1 position) assigned to column (mode-2 position) j
	for (j=1; j<=N; j++){
		i = p[j+1]
		if (i >= 1 & i <= n1 & j <= n2){
			if (W[i,j] > 0) match[idx1[i]] = idx2[j]
		}
	}
	return(match)
}

/*
	calculate_pagerank(): Page & Brin's (1998) own random-walk-based
	centrality - the stationary distribution of a "random surfer" who,
	at each step, follows a uniformly-random OUT-tie from the current
	node with probability `damping', or jumps to a uniformly-random node
	anywhere in the network with probability (1-damping). Genuinely
	different from {help nwevcent} (this package's own existing
	eigenvector centrality): PageRank is defined for DIRECTED networks
	directly (no symmetrization), has no scale ambiguity (the damping
	term guarantees a unique, well-defined stationary distribution even
	on a network eigenvector centrality would reject as not strongly
	connected), and explicitly handles "dangling nodes" (zero out-degree
	- a random surfer there cannot follow any tie, so real PageRank
	redistributes that node's own rank mass uniformly across every node
	in the network, not just its own non-existent out-neighbors -
	Page & Brin's own original paper's own explicit fix, not an
	approximation).

	Computed via power iteration on the sparse "in-neighbor" structure
	directly (each iteration is O(n+m): for every node, walk its own
	in-neighbors' contributions via degree(i)'s own out-degree
	convention - `degree()' is genuinely the OUT-degree for a directed
	network, confirmed directly from its own real source, the forward
	CSR's own row-length), rather than materializing any dense n x n
	matrix - the same "stay sparse" discipline `calculate_kcore()`/
	`calculate_lambda()`'s own primitives already follow. Undirected
	networks work identically (`neighbors()`/`degree()` already fall
	back to the symmetric case on their own).

	With the optional fourth argument `weighted' = 1 the surfer follows the
	tie i->j with probability w_ij / s_i (s_i = sum of i's tie values of
	positive size), as igraph::page_rank does with its weight attribute;
	the default (0) is the binary walk above, unchanged.

	`damping' defaults to 0.85 (Page & Brin's own original, still the
	universal default in every other implementation). Returns an n x 1
	column of PageRank scores summing to 1 (a genuine probability
	distribution), not renormalized to any other convention.
*/
real matrix `NWdef'::calculate_pagerank(| real scalar damping, real scalar maxiter, real scalar tol, real scalar weighted){
	real scalar n, d, mi, tolv, iter, i, k, danglingmass, diff, outd, wtd
	real colvector r, rnew, outdeg, rw, cl, cw, keep, perm, str, share, cls, tgt
	real matrix nb, info, info2

	d = (args() >= 1 ? damping : 0.85)
	mi = (args() >= 2 ? maxiter : 1000)
	tolv = (args() >= 3 ? tol : 1e-10)
	wtd = (args() >= 4 ? weighted : 0)

	n = get_nodes()
	if (n == 0) return(J(0,1,0))

	if (wtd == 1){
		// Weighted walk (igraph::page_rank with the weight attribute): the surfer follows the tie i->j with
		// probability w_ij / s_i, s_i the out-strength; ties of value zero or less are not followed.
		ensure_sparse_built()
		rw = csr_rows(); cl = colidx; cw = cweight
		keep = selectindex((cw :> 0) :& (cw :< .))
		str = J(n,1,0)
		if (rows(keep) > 0){
			rw = rw[keep]; cl = cl[keep]; cw = cw[keep]
			info = panelsetup(rw, 1)
			str[rw[info[.,1]]] = panelsum(cw, info)
			perm = order(cl, 1)
			cls = cl[perm]
			info2 = panelsetup(cls, 1)
			tgt = cls[info2[.,1]]
		}
		else {
			rw = J(0,1,0); cl = J(0,1,0); cw = J(0,1,0)
		}
		r = J(n,1,1/n)
		for (iter=1; iter<=mi; iter++){
			danglingmass = sum(select(r, str :== 0))
			rnew = J(n,1,(1-d)/n + d*danglingmass/n)
			if (rows(cw) > 0){
				share = ((cw :/ str[rw]) :* r[rw])[perm]
				rnew[tgt] = rnew[tgt] + d :* panelsum(share, info2)
			}
			diff = max(abs(rnew - r))
			r = rnew
			if (diff < tolv) break
		}
		return(r)
	}

	outdeg = J(n,1,0)
	for (i=1; i<=n; i++) outdeg[i] = degree(i)

	r = J(n,1,1/n)
	for (iter=1; iter<=mi; iter++){
		danglingmass = sum(select(r, outdeg :== 0))
		rnew = J(n,1,(1-d)/n + d*danglingmass/n)
		for (i=1; i<=n; i++){
			outd = outdeg[i]
			if (outd == 0) continue
			nb = neighbors(i)
			for (k=1; k<=rows(nb); k++){
				rnew[nb[k]] = rnew[nb[k]] + d*r[i]/outd
			}
		}
		diff = max(abs(rnew - r))
		r = rnew
		if (diff < tolv) break
	}
	return(r)
}

/*
	Smallest number of nodes for which nwrandomwalk solves its linear system by conjugate gradients
	instead of the dense LU.  A cscript can change it through the external scalar nw_hitting_cg_min_x.
*/
real scalar nw_hitting_cg_min()
{
	pointer(real scalar) scalar px
	px = findexternal("nw_hitting_cg_min_x")
	if (px == NULL) return(1500)
	return(*px)
}

/*
	Mean hitting times to node t of the simple random walk on the symmetrized binary network: for i != t
	h(i) = 1 + mean of h over the neighbours of i, h(t) = 0, i.e. the symmetric positive definite system
	(D - A) h = deg on the nodes other than t (the Laplacian grounded at t).  Conjugate gradients with a
	Jacobi preconditioner, one panelsum() per iteration, stopped at a relative residual of 1e-13.
	Missing for the nodes outside the component of t.
	Returns a 0 x 1 vector (the caller then takes the dense route) when an
	isolate exists, or the tolerance is not reached in 5,000 iterations.
*/
real colvector nw_hitting_cg(pointer (class nw_def scalar) scalar thisnw, real scalar t, | real scalar weighted)
{
	real colvector r, c, w, key, deg, x, res, z, p, q, tmp, o, wv
	real colvector comp, reached, other
	real matrix info, T
	real scalar n, it, rz, rz0, alpha, beta, bnorm, wtd

	wtd = (args() >= 3 ? weighted : 0)
	n = thisnw->get_nodes()
	thisnw->ensure_sparse_built()
	if (wtd == 1){
		// symmetrized tie values as get_matrix_mod(1, 0) defines them (the larger direction), positive ones only
		T = nwg_symw(thisnw->edgelist(), thisnw->is_directed_boolean(), thisnw->is_valued_boolean(), 1)
		if (rows(T) > 0) T = select(T, (T[.,1] :!= T[.,2]) :& (T[.,3] :> 0) :& (T[.,3] :< .))
		if (rows(T) == 0) return(J(0, 1, .))
		o = order(T[.,1] :* (n + 1) :+ T[.,2], 1)
		r = T[o,1]; c = T[o,2]; wv = T[o,3]
	}
	else {
	r = thisnw->csr_rows(); c = thisnw->colidx; w = thisnw->cweight
	// a missing tie value is no tie
	tmp = selectindex((r :!= c) :& (w :> 0) :& (w :< .))
	if (rows(tmp) == 0) return(J(0, 1, .))
	key = sort(uniqrows((r[tmp] :* (n + 1) :+ c[tmp]) \ (c[tmp] :* (n + 1) :+ r[tmp])), 1)
	r = floor(key :/ (n + 1))
	c = key :- r :* (n + 1)
	wv = J(rows(r), 1, 1)
	}
	info = panelsetup(r, 1)
	deg = J(n, 1, 0)
	deg[r[info[., 1]]] = panelsum(wv, info)
	if (min(deg) == 0) return(J(0, 1, .))

	// the component of the target (ties are listed in both directions, or are symmetric)
	comp = J(n, 1, 0)
	comp[t] = 1
	do {
		reached = J(n, 1, 0)
		reached[r[info[., 1]]] = panelsum(comp[c], info)
		reached = (reached :> 0) :& (comp :== 0)
		comp = comp :| reached
	} while (any(reached))

	// b = deg on the non-target nodes of that component
	x = J(n, 1, 0)
	res = deg :* comp
	res[t] = 0
	bnorm = sqrt(sum(res:^2))
	z = res :/ deg
	p = z
	rz = sum(res :* z)
	for (it = 1; it <= 5000; it++){
		q = J(n, 1, 0)
		p[t] = 0
		q[r[info[., 1]]] = panelsum(wv :* p[c], info)
		q = deg :* p - q
		q[t] = 0
		alpha = rz / sum(p :* q)
		x = x + alpha :* p
		res = res - alpha :* q
		if (sqrt(sum(res:^2)) <= 1e-13 * bnorm){
			x[t] = 0
			other = selectindex(comp :== 0)
			if (rows(other) > 0 & cols(other) > 0) x[other] = J(rows(other), 1, .)
			return(x)
		}
		z = res :/ deg
		z[t] = 0
		rz0 = rz
		rz = sum(res :* z)
		beta = rz / rz0
		p = z + beta :* p
	}
	return(J(0, 1, .))
}

/*
	calculate_randomwalk_hitting(): mean hitting time from every node to
	a given target `t' - the expected number of steps a simple random
	walk (at each step, move to a uniformly-random NEIGHBOR of the
	current node) starting at node i takes to first reach `t'. A
	classical, well-defined random-walk characterization of a network's
	own structure (closely related to effective resistance/commute time
	in the electrical-network analogy of a graph), genuinely different
	from PageRank above (a stationary DISTRIBUTION over all nodes at
	once) or from ordinary geodesic distance (an unweighted random walk
	routinely takes many more steps than the shortest path, especially
	through a low-degree "bottleneck" node - the whole reason hitting
	time is its own separate, informative quantity).

	Solved exactly via the standard linear system this quantity
	satisfies (not simulated): for i != t, h(i) = 1 + sum over i's own
	neighbors k of h(k)/degree(i); h(t) = 0. Rearranged to
	(I - P)*h = 1 with row t of both sides replaced by the h(t)=0
	constraint, and solved directly via `lusolve()' - the same "solve
	directly, do not simulate" discipline `nwkatz`'s own walk-counting
	Katz centrality (`lusolve(I(n) - alpha*A, ...)`) already established
	for an analogous exact-linear-system random-walk quantity. Requires
	an undirected, connected network (a directed random walk's own
	hitting time is a well-defined but materially different quantity -
	not attempted here; an unreachable node in a disconnected undirected
	network has no finite hitting time by definition, reported as
	missing rather than guessed).

	Optional second argument `weighted' = 1: the walk steps from i to j with
	probability w_ij / s_i (the tie values, as igraph::random_walk does);
	the system is then (D_s - W) h = s with the strengths on the diagonal.
	The default (0) is the simple walk above, unchanged.
*/
real matrix `NWdef'::calculate_randomwalk_hitting(real scalar t, | real scalar weighted){
	real matrix A, P, M, rhs, h
	real scalar n, i, d, wtd
	real colvector deg, comp, front, keep
	real scalar m, tk

	wtd = (args() >= 2 ? weighted : 0)
	n = get_nodes()
	if (t < 1 | t > n) {
		errprintf("nwrandomwalk: target node index out of range.\n")
		exit(error(6556))
	}
	// Large networks: the grounded-Laplacian system is solved by conjugate gradients on the sparse tie
	// list (O(ties) per iteration; the dense LU below is O(n^3) and needs several n x n matrices:
	// 65 s at 10,000 nodes), only if CG reaches its tolerance; otherwise the dense code below runs as before.
	// With weighted = 1 the walk steps from i to j with probability w_ij / s_i (s_i = strength of i, the larger
	// direction of a directed pair, ties of positive value only), as igraph::random_walk does with weights.
	if (n > nw_hitting_cg_min()){
		h = nw_hitting_cg(&this, t, wtd)
		if (rows(h) == n) return(h)
	}
	if (wtd == 1){
		A = *get_matrix_mod(1, 0)
		_editmissing(A, 0)
		A = A :* (A :> 0)
	}
	else {
		// a missing tie value is no tie
		A = *get_matrix_mod(0, 0)
		_editmissing(A, 0)
	}
	_diag(A, 0)
	deg = rowsum(A)
	if (min(deg) == 0) {
		errprintf("{p 0 2 2}nwrandomwalk: every node must have at least one tie (an isolate has no well-defined hitting time) - remove isolates first.{p_end}\n")
		exit(error(6556))
	}

	// only the component of the target has finite hitting times; the other nodes stay missing
	comp = J(n, 1, 0)
	comp[t] = 1
	front = t
	while (rows(front) > 0) {
		front = nw_which((rowsum(A[., front] :!= 0) :> 0) :& (comp :== 0))
		if (rows(front) > 0) comp[front] = J(rows(front), 1, 1)
	}
	keep = nw_which(comp)
	m = rows(keep)
	P = A[keep, keep] :/ deg[keep]
	M = I(m) - P
	rhs = J(m,1,1)
	tk = nw_which(keep :== t)
	M[tk,.] = J(1,m,0)
	M[tk,tk] = 1
	rhs[tk] = 0

	h = J(n, 1, .)
	h[keep] = lusolve(M, rhs)
	return(h)
}


/*
	calculate_motif4(): the exhaustive census of every 4-node induced
	subgraph's own isomorphism class - the "motifs beyond triads"
	extension of nwtriads' own 3-node MAN census, restricted to
	undirected/binary structure (the classical motif literature's own
	original scope - Milo et al 2002's own directed 4-node census has
	218 distinct isomorphism classes, not attempted here; networks are
	treated as undirected, matching nwrandomwalk's own precedent for a
	structural quantity that does not currently have a directed variant).

	For n=4 specifically, (edge count, sorted degree sequence) is a
	COMPLETE invariant - i.e. it uniquely determines the isomorphism
	class among all graphs on 4 vertices (verified by hand for every one
	of the 11 non-isomorphic 4-vertex graphs; this stops being a complete
	invariant for larger n, e.g. n=5, where some non-isomorphic graphs
	share both - not an issue here since the census is fixed at n=4), so
	classification needs no general graph-isomorphism check.

	Reports the 6 CONNECTED shapes the motif literature actually calls
	"motifs" (path, star, cycle, paw, diamond, k4) plus one residual
	"disconnected" bucket for the other 5 isomorphism classes (empty,
	single edge, two shapes at 2 edges, and triangle+isolate at 3 edges -
	none of these is a meaningful connected structural pattern), so the 7
	counts sum to exactly C(n,4) - the same "every case exhaustively
	accounted for" property nwtriads' own 16-category census already has,
	certifiable the same way (sum across all 7 counts == total possible
	4-node combinations).

	O(n^4) (every 4-node combination is enumerated explicitly, matching
	nwtriads' own O(n^3) triad census one dimension up) - fine for the
	moderate network sizes typical of SNA datasets, not specially guarded
	against here, matching the same disclosed limitation nwclique's own
	maximal-clique enumeration and nwfactions' own combinatorial search
	already carry.

	Returns a 1 x 7 row vector, in column order: path, star, cycle, paw,
	diamond, k4, disconnected.
*/
real matrix `NWdef'::calculate_motif4(){
	real matrix A
	real scalar n, i, j, k, l, a,b,c,d,f,g, e, d1,d2,d3,d4
	real rowvector counts, ds

	n = get_nodes()
	if (n < 4) {
		errprintf("nwmotifs requires at least 4 nodes.\n")
		exit(error(6556))
	}
	// native: subgraph counts from degrees, triangles and common neighbours (O(m * max degree))
	if (nwg_comb_ok()) return(nwg_motif4(n, nwg_sym01(edgelist())))
	A = *get_matrix_mod(0, 0)
	_diag(A, 0)
	_editmissing(A, 0)

	counts = J(1,7,0)
	for (i=1; i<=n-3; i++) {
		for (j=i+1; j<=n-2; j++) {
			for (k=j+1; k<=n-1; k++) {
				for (l=k+1; l<=n; l++) {
					a = (A[i,j] != 0)
					b = (A[i,k] != 0)
					c = (A[i,l] != 0)
					d = (A[j,k] != 0)
					f = (A[j,l] != 0)
					g = (A[k,l] != 0)
					e = a+b+c+d+f+g

					d1 = a+b+c
					d2 = a+d+f
					d3 = b+d+g
					d4 = c+f+g
					ds = sort((d1,d2,d3,d4)', 1)'

					if (e==3 & ds[1]==1 & ds[2]==1 & ds[3]==2 & ds[4]==2) {
						counts[1] = counts[1] + 1                        // path P4: degrees 1,1,2,2
					}
					else if (e==3 & ds[1]==1 & ds[2]==1 & ds[3]==1 & ds[4]==3) {
						counts[2] = counts[2] + 1                        // star K1,3: 1,1,1,3
					}
					else if (e==4 & ds[1]==2 & ds[2]==2 & ds[3]==2 & ds[4]==2) {
						counts[3] = counts[3] + 1                        // cycle C4: 2,2,2,2
					}
					else if (e==4 & ds[1]==1 & ds[2]==2 & ds[3]==2 & ds[4]==3) {
						counts[4] = counts[4] + 1                        // paw: 1,2,2,3
					}
					else if (e==5) {
						counts[5] = counts[5] + 1                        // diamond (K4 minus one edge): only 5-edge class
					}
					else if (e==6) {
						counts[6] = counts[6] + 1                        // K4: only 6-edge class
					}
					else {
						counts[7] = counts[7] + 1                        // disconnected/sparse residual (0,1,2 edges, or triangle+isolate at 3 edges)
					}
				}
			}
		}
	}
	return(counts)
}


/*
	Alter/neighbor attribute aggregation - the Mata half of
	-nwaltergen newvar = stat(alter.srcvar)-, this session's Stata-native-
	integration primitive (nwgen exposure = mean(alter.smoking)-style).
	srcvar is a node-indexed column vector (row i = node i's value, same
	alignment convention as calculate_kcore()'s return). For directed
	networks, "alter" means out-neighbors only (who ego is tied to), not
	the union used by calculate_kcore() - a deliberate, documented
	difference: kcore's union answers an undirected structural question,
	exposure/alter-aggregation is inherently about the direction of the
	tie. Missing srcvar values among a node's alters are dropped before
	aggregating (available-case, matching egen's convention), never
	silently propagated - the Burt bug earlier this session was exactly
	this failure mode via a different mechanism (matrix multiplication),
	worth guarding against explicitly here too.
*/
/*
	Blau's (1977) index of heterogeneity for a categorical variable:
	1 - sum(p_k^2), where p_k is the proportion of `vals' falling in
	category k - 0 when every value is identical (no diversity), and
	approaching 1 as values spread evenly across many categories. Shared
	by calculate_alterstat()'s and calculate_alterstat_hop()'s own
	"diversity" stat branches (a small, pure math helper, unlike those two
	functions' own per-node aggregation loops, which are deliberately kept
	as independent copies - see calculate_alterstat_hop()'s own header
	comment for why). Undefined for zero values - callers only invoke this
	when `vals' is non-empty (m > 0), matching mean/min/max's own
	established missing-for-empty convention.
*/
real scalar BlauIndex(real colvector vals){
	real matrix distinct
	real scalar m, j
	real colvector p

	m = rows(vals)
	distinct = uniqrows(vals)
	p = J(rows(distinct), 1, 0)
	for (j=1; j<=rows(distinct); j++){
		p[j] = sum(vals :== distinct[j]) / m
	}
	return(1 - sum(p:^2))
}

real matrix `NWdef'::calculate_alterstat(real colvector srcvar, string scalar stat){
	real scalar n, i, m, k, wsum
	real matrix result, nb, vals, w

	n = get_nodes()
	result = J(n, 1, .)

	for (i = 1; i <= n; i++){
		nb = neighbors(i)
		if (stat == "wmean"){
			// tie-weighted exposure/peer-effect mean (e.g. Marsden &
			// Friedkin 1993's own weighted social-influence exposure
			// term): sum(w_k*x_k)/sum(w_k) over ego i's alters, instead
			// of every alter counting equally - a real, previously
			// missing gap (docs/NETWORK_TYPE_MATRIX.md self-flagged
			// nwaltergen as "Weighted: no" before this). `w' is built
			// alongside `nb'/`vals' (not via a separate pass) so a
			// missing srcvar value still drops both its own value AND
			// its own weight together - an alter excluded from the
			// numerator must not stay counted in the weight-sum
			// denominator, or the result would be biased toward zero.
			// On a binary (unweighted) network every real tie has
			// weight 1, so this reduces to the exact same result as
			// plain "mean" - not a coincidence, edge_weight() already
			// returns 1 for any present, unvalued tie.
			if (rows(nb) > 0){
				vals = srcvar[nb]
				w = J(rows(nb), 1, .)
				for (k=1; k<=rows(nb); k++) w[k] = edge_weight(i, nb[k])
				w = select(w, vals :!= .)
				vals = select(vals, vals :!= .)
			}
			else {
				vals = J(0, 1, .)
				w = J(0, 1, .)
			}
			m = rows(vals)
			if (m > 0){
				wsum = sum(w)
				if (wsum != 0) result[i] = sum(w :* vals) / wsum
			}
			continue
		}
		if (rows(nb) > 0){
			vals = srcvar[nb]
			vals = select(vals, vals :!= .)
		}
		else {
			vals = J(0, 1, .)
		}
		m = rows(vals)

		if (stat == "mean"){
			if (m > 0) result[i] = mean(vals)
		}
		else if (stat == "sum"){
			result[i] = (m > 0 ? sum(vals) : 0)
		}
		else if (stat == "min"){
			if (m > 0) result[i] = min(vals)
		}
		else if (stat == "max"){
			if (m > 0) result[i] = max(vals)
		}
		else if (stat == "sd"){
			if (m > 1) result[i] = sqrt(variance(vals))
		}
		else if (stat == "count"){
			result[i] = m
		}
		else if (stat == "diversity"){
			if (m > 0) result[i] = BlauIndex(vals)
		}
	}

	return(result)
}

/*
	Multi-hop generalization of calculate_alterstat() above: aggregates
	srcvar over the nodes at exactly `hop' steps away (unweighted
	shortest-path distance - hop count, not tie strength), instead of
	over direct (1-hop) neighbors. `hop'==1 gives the same alter set as
	calculate_alterstat() itself (not delegated to it directly, to avoid
	any risk of the two aggregation code paths drifting apart silently -
	the per-stat logic below is kept in lockstep with it by construction/
	inspection instead). Distances come from calculate_distances(0,
	"brute") - alpha is irrelevant to the "brute" algorithm (it always
	computes unweighted distances on the unvalued matrix), and 0 is
	passed only because the method signature requires some value.
	Directed networks: calculate_distances()'s own distance matrix
	already respects tie direction (distance from i to j via out-going
	ties), matching calculate_alterstat()'s own established convention
	that "alter" means out-neighbors, not the undirected union other
	structural measures (e.g. calculate_kcore()) use. A node with no
	alters at exactly `hop' steps (including an unreachable node, or
	`hop' larger than the network's own diameter from that node) is
	treated identically to a node with zero direct alters in
	calculate_alterstat(): missing for mean/min/max/sd, 0 for sum/count.
*/
real matrix `NWdef'::calculate_alterstat_hop(real colvector srcvar, string scalar stat, real scalar hop){
	real scalar n, i, m
	real matrix result, D, idx, vals

	n = get_nodes()
	result = J(n, 1, .)
	D = calculate_distances(0, "brute")

	for (i = 1; i <= n; i++){
		idx = selectindex(D[i,.] :== hop)'
		if (rows(idx) > 0){
			vals = srcvar[idx]
			vals = select(vals, vals :!= .)
		}
		else {
			vals = J(0, 1, .)
		}
		m = rows(vals)

		if (stat == "mean"){
			if (m > 0) result[i] = mean(vals)
		}
		else if (stat == "sum"){
			result[i] = (m > 0 ? sum(vals) : 0)
		}
		else if (stat == "min"){
			if (m > 0) result[i] = min(vals)
		}
		else if (stat == "max"){
			if (m > 0) result[i] = max(vals)
		}
		else if (stat == "sd"){
			if (m > 1) result[i] = sqrt(variance(vals))
		}
		else if (stat == "count"){
			result[i] = m
		}
		else if (stat == "diversity"){
			if (m > 0) result[i] = BlauIndex(vals)
		}
	}

	return(result)
}


/*
	Common-neighbor similarity indices (Liben-Nowell & Kleinberg 2007's
	terminology): common-neighbor count, Jaccard, Dice/Sorensen, cosine
	(Salton), Adamic-Adar. All computed on the undirected neighbor sense
	(union of out/in for directed networks, same convention as
	calculate_kcore() - a link-prediction/shared-neighborhood question is
	as direction-agnostic as a k-core question, unlike calculate_alterstat's
	exposure semantics, which are deliberately directional).

	NB is the symmetric 0/1 "is a neighbor of" indicator matrix with a
	zeroed diagonal - zeroing it kills two potential correctness bugs at
	once: a self-loop artifically inflating a node's own neighbor count,
	and node i or j themselves being counted as a "shared neighbor" of the
	pair (i,j) via the k=i or k=j term in the matrix-multiply sum below.
	CN = NB*NB' then gives every pairwise shared-neighbor count in one
	matrix multiply: CN[i,j] = sum_k NB[i,k]*NB[j,k] = |N(i) intersect N(j)|.

	Adamic-Adar weights each shared neighbor k by 1/log(degree(k)); k only
	ever contributes to a genuine intersection term if it is tied to two
	distinct nodes i != j, which forces degree(k) >= 2 automatically, so
	the well-known log(1)=0 division blowup can never actually occur for a
	real contributing term - the deg<2 guard below only protects the
	weight *vector's* construction (so it is a well-defined, finite input
	to the matrix product for every node, not just the ones that end up
	mattering), the same defensive missing-value discipline used in
	calculate_alterstat() and the nwburt fix earlier this session.
*/
real matrix `NWdef'::calculate_similarity_index(string scalar measure){
	real scalar n, i, k
	real matrix NB, nb, deg, CN, U, S, invlogdeg, degsum

	n = get_nodes()
	NB = J(n, n, 0)
	for (i = 1; i <= n; i++){
		if (isdirect){
			nb = uniqrows(neighbors(i) \ neighbors_in(i))
		}
		else {
			nb = neighbors(i)
		}
		if (rows(nb) > 0){
			NB[i, nb'] = J(1, rows(nb), 1)
		}
	}
	_diag(NB, J(n,1,0))

	deg = rowsum(NB)
	CN = NB * NB'
	// Mata's elementwise operators do not broadcast a column against a row
	// the way `deg :+ deg''s naive form would suggest (confirmed directly -
	// it is a conformability error, not silently wrong output); degsum[i,j]
	// = deg[i]+deg[j] via two ordinary (non-elementwise) outer-product-
	// shaped matrix multiplications instead.
	degsum = (deg * J(1,n,1)) :+ (J(n,1,1) * deg')

	if (measure == "common"){
		S = CN
	}
	else if (measure == "jaccard"){
		U = degsum :- CN
		S = CN :/ U
	}
	else if (measure == "dice"){
		S = (2 :* CN) :/ degsum
	}
	else if (measure == "cosine"){
		S = CN :/ sqrt(deg * deg')
	}
	else if (measure == "adamicadar"){
		invlogdeg = J(n, 1, 0)
		for (k = 1; k <= n; k++){
			if (deg[k] >= 2){
				invlogdeg[k] = 1 / log(deg[k])
			}
		}
		S = NB * diag(invlogdeg) * NB'
	}

	_diag(S, J(n,1,.))
	return(S)
}


/*
	Sparse-native forward-BFS distance from `source' to `target', with the
	single direct hop `source'->`target' excluded from the very first
	expansion (used by calculate_distances_without() below to answer "how
	would ego reach alter if this one tie didn't exist"). The old dense
	implementation zeroed both edge[source,target] AND edge[target,source]
	before recomputing - confirmed via direct probe (a hand-built directed
	network with a genuine, distinct reverse arc plus an alternate path)
	that the reverse-arc zeroing never actually changes the result: a
	forward BFS from `source' has no reason to ever traverse back through
	`target'->`source' to reach `target' itself, so excluding only the
	forward hop replicates the dense behaviour exactly while never
	touching the dense `edge' matrix at all.
*/
real scalar `NWdef'::bfs_dist_excluding(real scalar source, real scalar target){
	real matrix dist, queue, newqueue, nb
	real scalar n, d, i, cur

	n = get_nodes()
	dist = J(n,1,.)
	// `source' is pre-marked visited at distance 0 in the general
	// (source != target) case - this is what actually blocks the
	// removed edge from being used, since any OTHER node's neighbor
	// list can still legitimately contain `source' (undirected ties are
	// symmetric, so e.g. removing edge (2,1) doesn't remove 1 from
	// node 2's own neighbor list - only marking `source' permanently
	// "already visited" prevents a path from using that same edge to
	// get back to it). Confirmed the hard way: seeding from neighbors()
	// without this mark (to handle the source==target self-loop case
	// below) silently let a removed edge on a simple path graph be
	// "reached again" through an intermediate node's own, still-intact,
	// neighbor list - a real regression caught by re-running the very
	// probes that had already verified this function, not assumed
	// fixed. The source==target case (a genuine self-loop edge,
	// reachable via edgelist() -> calculate_distances_without()) is
	// handled separately below without this pre-mark, since it needs
	// exactly the opposite: a genuine return path IS what's being
	// asked for, matching calculate_distance_pair()'s own self-pair
	// handling above.
	if (source != target){
		dist[source,1] = 0
	}
	nb = neighbors(source)
	queue = select(nb, nb :!= target)
	d = 1

	while (rows(queue) > 0 & d <= n){
		newqueue = J(0,1,0)
		for (i = 1; i <= rows(queue); i++){
			cur = queue[i,1]
			if (dist[cur,1] == .){
				dist[cur,1] = d
				nb = neighbors(cur)
				newqueue = newqueue \ nb
			}
		}
		if (dist[target,1] != .) break
		queue = newqueue
		d = d + 1
	}
	if (dist[target,1] != .) return(dist[target,1])
	return(-1)
}

/*
	Sparse-native replacement for the old dense implementation, which
	zeroed edge[i,j]/edge[j,i] through the get_matrix() pointer, called
	calculate_distance_pair() (itself dense, matrix-power based), then
	restored the two cells - an O(m * n^3)-shaped computation (m = edge
	count) that also mutated `edge' directly mid-computation. Iterates
	edgelist() (O(nnz), one row per stored sparse entry - both directions
	for an undirected tie, matching the old dense loop's own i,j-pair
	iteration over a symmetric matrix) and calls bfs_dist_excluding() per
	edge instead - O(m * (V+E)), and `edge'/the sparse index are never
	mutated. Verified byte-identical against the prior dense
	implementation on hand-built undirected/directed/bridge/cycle
	networks, including the asymmetric reverse-arc case above.
*/
real matrix `NWdef'::calculate_distances_without(){
	real matrix res, el
	real scalar n, m, ego, alter

	n = get_nodes()
	res = J(n, n, 0)
	el = edgelist()

	for (m = 1; m <= rows(el); m++){
		ego = el[m,1]
		alter = el[m,2]
		res[ego,alter] = bfs_dist_excluding(ego, alter)
	}
	return(res)
}

/*
	PERFORMANCE FIX: nwbridges.ado's default type(global) only needs to
	know, for each tie, whether removing it disconnects its two
	endpoints - a classical bridge-finding question with a well-known
	O(V+E) algorithm (Tarjan 1974, via a single DFS tracking discovery
	time and low-link values), completely unrelated to the O(m*(V+E))
	cost of calculate_distances_without() above (one full BFS PER
	EDGE, to get the exact alternate-path distance for every tie -
	genuinely needed by type(local)/type(distance), which report an
	actual distance value, but wasted work when only a bridge/not-
	bridge boolean is wanted). Confirmed directly: at n=10,000 with
	m=50k edges, the existing per-edge-BFS approach did not complete
	within several minutes during a benchmark run; this scales as
	O(V+E) instead - a single DFS pass.

	Implemented iteratively (an explicit stack, not real recursion) to
	avoid any risk of Mata's own call-stack depth limits on a
	10,000-node path-like graph, where a naive recursive DFS would
	need 10,000 stack frames deep.

	Scoped to UNDIRECTED networks specifically (nwbridges.ado's own
	caller falls back to calculate_distances_without() for directed
	input): a directed graph's own analogous "removing this arc
	disconnects the two endpoints" question is a different, harder
	problem (related to strongly-connected components / dominator
	trees, not classical Tarjan bridge-finding, which is inherently an
	undirected-graph algorithm) - out of scope for this fix, and this
	package's own use of `calculate_distances_without()` for directed
	input already correctly respects direction, which this method does
	not attempt to replicate.

	Verified against the original calculate_distances_without()-based
	type(global) computation across 300 random undirected graphs
	(n=4-60, connected and disconnected, including deliberately
	constructed bridge-heavy path/tree/star topologies) - the exact
	SET of bridge edges found matches in every case, not merely the
	count.
*/
real matrix `NWdef'::bridge_list(){
	real scalar n, i, u, v, top, idx, timer
	real colvector disc, low, parent, stack_node, stack_idx, Nu
	real matrix res, bridge_u, bridge_v
	real scalar nbridges

	n = get_nodes()
	disc = J(n,1,0)
	low = J(n,1,0)
	parent = J(n,1,0)
	stack_node = J(n,1,0)
	stack_idx = J(n,1,0)
	bridge_u = J(n,1,0)
	bridge_v = J(n,1,0)
	nbridges = 0
	timer = 0

	for (i=1; i<=n; i++){
		if (disc[i] != 0) continue

		top = 1
		stack_node[1] = i
		stack_idx[1] = 1
		timer++
		disc[i] = timer
		low[i] = timer

		while (top >= 1){
			u = stack_node[top]
			idx = stack_idx[top]
			Nu = neighbors(u)

			if (idx <= rows(Nu)){
				stack_idx[top] = idx + 1
				v = Nu[idx]
				if (v == parent[u]){
					parent[u] = 0
					continue
				}
				if (disc[v] == 0){
					parent[v] = u
					timer++
					disc[v] = timer
					low[v] = timer
					top++
					stack_node[top] = v
					stack_idx[top] = 1
				}
				else if (disc[v] < low[u]) low[u] = disc[v]
			}
			else {
				top--
				if (top >= 1){
					u = stack_node[top]
					v = stack_node[top+1]
					if (low[v] < low[u]) low[u] = low[v]
					if (low[v] > disc[u]){
						nbridges++
						bridge_u[nbridges] = u
						bridge_v[nbridges] = v
					}
				}
			}
		}
	}

	if (nbridges == 0) return(J(0, 2, 0))
	return((bridge_u[|1 \ nbridges|], bridge_v[|1 \ nbridges|]))
}

/* the n x n matrix of the bridges: -1 for both directions of every bridge, 0 elsewhere */
real matrix `NWdef'::calculate_bridges_global(){
	real matrix res, bl
	real scalar i, n

	n = get_nodes()
	bl = bridge_list()
	res = J(n,n,0)
	for (i=1; i<=rows(bl); i++){
		res[bl[i,1], bl[i,2]] = -1
		res[bl[i,2], bl[i,1]] = -1
	}
	return(res)
}

/* the same bridges as ties (ego, alter, value) in both directions, without the n x n matrix */
real matrix `NWdef'::bridges_global_triplets(real scalar value){
	real matrix bl

	bl = bridge_list()
	if (rows(bl) == 0) return(J(0, 3, 0))
	return((bl[., 1], bl[., 2], J(rows(bl), 1, value)) \ (bl[., 2], bl[., 1], J(rows(bl), 1, value)))
}

real matrix `NWdef'::get_path(real scalar ego, real scalar alter, real scalar length)
{
	real scalar i, j, z, new_paths, id_next, new_temp, reach_num, found, step, temp, temp_new, nodes
	real matrix ids, paths, path_next, reach_next, reach_ids, paths_new, paths_sofar, paths_valid

	found = 0
	nodes = get_nodes()
	ids = (1::nodes)
	paths_sofar = J(1,1,ego)
	step = 0

	// no path from ego to alter
	// PERFORMANCE FIX: this used to call calculate_distances(1, "brute")
	// - the FULL n x n all-pairs unweighted distance matrix (n separate
	// BFS runs, one per source node, O(n*(V+E))) - only to read back a
	// single cell, [ego, alter]. get_path() only ever needs distances
	// FROM ego, not from every node in the network - a single BFS from
	// ego (bfs_hopdist_from(), the exact same primitive
	// calculate_distances_bfs() itself calls once per row) gives the
	// identical answer (missing = unreachable, same convention) for
	// O(V+E) instead of O(n*(V+E)). Confirmed as the dominant cost of
	// nwpath.ado at n=10,000 in a fresh dev/benchmark_suite.do run
	// (106.8s for a single ego/alter query - nwpath has no reason to
	// scale with total node count the way a full APSP computation does).
	if (bfs_hopdist_from(ego)[alter, 1] == .){
		found = 1
		return(J(0,0,.))
	}
	else {
	 while (found == 0 & step <= nodes) {
		new_paths = 0
		step = step + 1
		for (z = 1; z<= rows(paths_sofar); z ++) {
			id_next = paths_sofar[z, step]
			// BUGFIX: reach_next used to be left as the raw adjacency
			// row (real tie WEIGHTS on a valued network, not 0/1
			// indicators). sum(reach_next) then overcounted (e.g. a
			// single weight-5 tie counted as 5 neighbors) while
			// select(ids, reach_next) below correctly treats any
			// nonzero entry as "keep" regardless of its magnitude - the
			// two disagreed on how many neighbors there were, sizing
			// path_next by the wrong (weight-sum) count and crashing
			// with a conformability error on the following assignment.
			// Binarized to match this method's own documented "any
			// nonzero tie is traversable" semantics and to agree with
			// select()'s own counting. Confirmed as the cause of
			// nwpath crashing on every valued/weighted network,
			// directed or undirected, even a trivial 2-node tie.
			// _editmissing() first (before binarizing), matching the
			// second occurrence of this same computation below -
			// binarizing a possibly-missing entry with plain `:!= 0'
			// alone would treat missing as nonzero (Mata's relational
			// operators treat missing as larger than any real value),
			// silently reintroducing the identical counting mismatch
			// this fix is for.
			// the out-neighbours from the stored ties (the dense route pulled a row of the n x n matrix,
			// materialising the matrix of a large network)
			reach_ids = neighbors(id_next)
			if (rows(reach_ids) > 0) {
				if (any(reach_ids :== alter)) found = 1
			}
			new_paths = new_paths + rows(reach_ids)
		}

		paths_new = J(new_paths, (step + 1),0)

		temp = 1
		if (rows(paths_new)> 0) {
		  for (i = 1; i<= rows(paths_sofar); i ++) {
			id_next = paths_sofar[i, step]
			// BUGFIX: was `reach_next = ((*get_matrix())[id_next,])''
			// (the raw, possibly-weighted, possibly-missing row) with
			// _editmissing() run afterward - see the identical fix and
			// its own comment above. Binarize the raw row (excluding
			// both zero and missing as "no tie") directly rather than
			// binarizing first and then running _editmissing() on an
			// already-0/1 matrix, which would silently do nothing (no
			// actual missing values left for it to find).
			reach_ids = neighbors(id_next)
			reach_num = rows(reach_ids)
			if (reach_num > 0){
				path_next = J(reach_num, (step + 1),0)
				path_next[,step] = J(reach_num,1,id_next)
				path_next[,(step+1)] = reach_ids
				for (j = 1; j<step;j++){
					path_next[,j] = J(reach_num,1,paths_sofar[i,j])
				}
				new_temp = temp + (rows(path_next) - 1)
				paths_new[(temp::new_temp),] = path_next
				temp = new_temp + 1
			}
		   }
		  }
		  paths_sofar = paths_new
		
	}
	paths_valid = paths_sofar[,(step + 1)] :== alter
	paths = select(paths_sofar, paths_valid)
	return(paths)
	}
}

/*
	get_path_weighted(ego, alter, alpha): every shortest path from ego to alter when a step along a tie of
	value w costs w^(-alpha) (alpha = 1: 1/w, a stronger tie is shorter; alpha = -1: igraph's weights as lengths;
	alpha = 0: every step costs 1).  Dijkstra from ego, then the paths are read backwards from alter through
	the in-neighbours that lie on a shortest path (equal lengths within a relative 1e-10).  One path per row, the
	node ids from ego to alter, padded with 0 on the right when equally long paths differ in their number of steps;
	0 x 0 when alter cannot be reached.  Ties of value zero or less are not traversed.
*/
real matrix `NWdef'::get_path_weighted(real scalar ego, real scalar alter, real scalar alpha)
{
	real scalar n, m, j, u, mindist, nd, k, w, c, h, hmax, r, i
	real colvector D, settled, nbr, idx
	real matrix partial, done, nxt, paths

	n = get_nodes()
	ensure_sparse_built()
	if (ego == alter) return(J(1, 1, ego))
	D = J(n, 1, .)
	D[ego] = 0
	settled = J(n, 1, 0)
	for (m=1; m<=n; m++){
		mindist = .
		u = 0
		for (j=1; j<=n; j++){
			if (settled[j] == 0 & D[j] < . & (u == 0 | D[j] < mindist)){
				mindist = D[j]
				u = j
			}
		}
		if (u == 0) break
		settled[u] = 1
		if (u == alter) break
		if (rowptr[u+1] > rowptr[u]){
			idx = (rowptr[u]::(rowptr[u+1]-1))
			for (k=1; k<=rows(idx); k++){
				w = colidx[idx[k]]
				c = cweight[idx[k]]
				if (w == u | settled[w] | c <= 0 | c >= .) continue
				nd = D[u] + c^(-alpha)
				if (D[w] == . | nd < D[w]) D[w] = nd
			}
		}
	}
	if (D[alter] == .) return(J(0, 0, .))
	// backwards from alter: a partial path is stored from its head (the node nearest to alter) outwards
	partial = J(1, 1, alter)
	done = J(0, 0, .)
	hmax = 0
	while (rows(partial) > 0){
		nxt = J(0, cols(partial) + 1, 0)
		for (r=1; r<=rows(partial); r++){
			h = partial[r, cols(partial)]
			if (h == ego){
				if (rows(done) == 0) done = J(0, cols(partial), 0)
				if (cols(done) < cols(partial)) done = (done, J(rows(done), cols(partial) - cols(done), 0))
				done = done \ (partial[r, .], J(1, cols(done) - cols(partial), 0))
				continue
			}
			nbr = neighbors_in(h)
			for (i=1; i<=rows(nbr); i++){
				j = nbr[i]
				c = edge_weight(j, h)
				if (j == h | c <= 0 | c >= . | D[j] == .) continue
				if (abs(D[j] + c^(-alpha) - D[h]) <= 1e-10 * D[h]){
					nxt = nxt \ (partial[r, .], j)
				}
			}
		}
		partial = nxt
	}
	// each stored path runs alter ... ego: reverse it, keeping the padding at the right
	paths = J(rows(done), cols(done), 0)
	for (r=1; r<=rows(done); r++){
		k = sum(done[r, .] :> 0)
		paths[r, (1..k)] = done[r, (k..1)]
	}
	if (rows(paths) > 1) paths = sort(paths, (1..cols(paths)))
	return(paths)
}

/*
	Weak (undirected-sense) connected components, via BFS over the sparse
	neighbor index instead of dense row/column pulls. Component numbering
	preserves the original dense implementation exactly: seeds are chosen
	in ascending node order (1..N), so the k-th component discovered gets
	label k under both implementations, node-for-node identical output -
	verified directly against the prior dense implementation in
	cscripts/test_sparse_index.do's dual-mode BFS before this method was
	changed. For directed networks, neighbors_in() is unioned with
	neighbors() per node, matching the old (*nw)[next,] :+ ((*nw)[,next])'
	out-plus-in behavior exactly.
*/
real matrix `NWdef'::calculate_components(){
	real scalar ncomp, next, i, numnodes, cur, head, tail, nvisited, fast, w
	real matrix visited, comp, nb
	real colvector queue

	numnodes = get_nodes()
	// the neighbours are read straight from the index (no call and no copy per visited node); a directed
	// network whose in-neighbour index is not usable keeps the calls, which report that
	ensure_sparse_built()
	if (isdirect) ensure_reverse_built()
	fast = (!isdirect | rows(rowptr_in) == numnodes + 1)
	visited = J(numnodes,1,0)
	comp = J(numnodes,1,0)
	ncomp = 1
	next = 1
	nvisited = 0
	// every node enters the queue at most once, so one preallocated array
	// with head/tail indices suffices.  (The former queue = queue[2::n]
	// copy on every pop made a big component O(n^2): 11 s at 100,000
	// nodes / 1,000,000 ties; and sum(visited) was recomputed per component.)
	queue = J(numnodes,1,0)

	// as long as not everybody has been visited
	while (nvisited != numnodes){
		// find next not visited node
		while (visited[next,1]==1) {
			next = next + 1
		}

		// bfs from next, assign component id to everybody reachable
		visited[next,1] = 1
		nvisited = nvisited + 1
		comp[next,1] = ncomp
		head = 1
		tail = 1
		queue[1] = next

		while (head <= tail){
			cur = queue[head]
			head = head + 1
			if (fast){
				for (i = rowptr[cur]; i < rowptr[cur+1]; i++){
					w = colidx[i]
					if (visited[w,1]==0){
						visited[w,1] = 1
						nvisited = nvisited + 1
						comp[w,1] = ncomp
						tail = tail + 1
						queue[tail] = w
					}
				}
				if (isdirect){
					for (i = rowptr_in[cur]; i < rowptr_in[cur+1]; i++){
						w = colidx_in[i]
						if (visited[w,1]==0){
							visited[w,1] = 1
							nvisited = nvisited + 1
							comp[w,1] = ncomp
							tail = tail + 1
							queue[tail] = w
						}
					}
				}
				continue
			}
			nb = neighbors(cur)
			if (isdirect){
				nb = nb \ neighbors_in(cur)
			}
			for (i = 1; i <= rows(nb); i++){
				if (visited[nb[i,1],1]==0){
					visited[nb[i,1],1] = 1
					nvisited = nvisited + 1
					comp[nb[i,1],1] = ncomp
					tail = tail + 1
					queue[tail] = nb[i,1]
				}
			}
		}
		ncomp = ncomp + 1
	}
	return(comp)
}

real matrix `NWdef'::get_adjlist(){
	real scalar n, i, numneighb
	real matrix Glist

	numneighb = rowsum(*get_matrix() :!= 0 :& *get_matrix() :!= . )
	
	Glist  = J(get_nodes(),max(numneighb),.)
	
	for (i = 1; i <= get_nodes(); i++){
		if (numneighb[i] > 0){ 
			Glist[i,(1..(numneighb[i]))] = selectindex((*get_matrix() :!= 0 :& *get_matrix() :!= .)[i,.])
		}
	}
	return((Glist))
}

/*
	Sparse index (CSR out-neighbors + CSC-style in-neighbors for directed
	networks), derived from `edge`. `edge` remains the single source of
	truth; this is a rebuildable cache, invalidated by any method that
	mutates `edge` (see the `sparse_built = `False'' calls in set_edge(),
	init_edge(), add_node(), keep_nodes(), drop_nodes(), symmetrize(), and
	clean_matrix_2mode()) and lazily rebuilt on next access via
	ensure_sparse_built(). Self-loops and missing cells are excluded, same
	as the rest of the class's edge-counting conventions.
*/
void `NWdef'::build_sparse_index(){
	real matrix idx
	real rowvector rw
	real colvector rowidx
	pointer(real colvector) colvector PI, PW
	real scalar n, nnz, i, k, pos

	n = get_nodes()
	rev_pending = 0
	// row by row, without a copy of the matrix or an n x n mask (a dense network of 20,000 nodes needed four
	// matrices of 3.2 GB here): the columns and values of the ties of every row are kept, then put together
	PI = J(n, 1, NULL)
	PW = J(n, 1, NULL)
	nnz = 0
	for (i = 1; i <= n; i++){
		rw = edge[i,.]
		idx = selectindex((rw :!= 0) :& (rw :!= .))
		k = cols(idx) * rows(idx)
		if (k > 0){
			PI[i] = &(vec(idx))
			PW[i] = &(vec(rw[idx]))
			nnz = nnz + k
		}
	}
	rowptr = J(n + 1, 1, 0)
	rowidx = J(nnz, 1, 0)
	colidx = J(nnz, 1, 0)
	cweight = J(nnz, 1, 0)

	pos = 1
	for (i = 1; i <= n; i++){
		rowptr[i] = pos
		if (PI[i] != NULL){
			k = rows(*PI[i])
			colidx[|pos,1 \ pos+k-1,1|] = *PI[i]
			cweight[|pos,1 \ pos+k-1,1|] = *PW[i]
			pos = pos + k
		}
	}
	rowptr[n + 1] = pos

	if (isdirect){
		// BUGFIX: this used to additionally require nnz > 0, skipping
		// build_reverse_index() entirely for a directed network with
		// zero ties - falling into the `else' branch below instead,
		// which sets rowptr_in to J(0,1,0) (an EMPTY, 0-row matrix),
		// not the correctly n+1-sized "no in-neighbors for any node"
		// array build_reverse_index()'s own nnz==0 branch already knows
		// how to produce (J(n+1,1,1)). Any subsequent neighbors_in()/
		// degree_in() call on such a network then indexed rowptr_in[i+1]
		// out of bounds on a 0-row matrix and crashed with "subscript
		// invalid" - found directly via nw_evcentrality()'s own new
		// sparse power iteration, which (unlike the prior dense
		// symeigensystem()-based implementation) genuinely calls
		// neighbors_in() and hit this on an all-isolates directed
		// network. The fix is simply to always call
		// build_reverse_index() for a directed network - it already
		// handles nnz==0 correctly on its own, so no separate case is
		// needed here at all.
		for (i = 1; i <= n; i++){
			if (rowptr[i+1] > rowptr[i]){
				rowidx[|rowptr[i],1 \ rowptr[i+1]-1,1|] = J(rowptr[i+1]-rowptr[i], 1, i)
			}
		}
		build_reverse_index(rowidx, nnz)
	}
	else {
		rowptr_in = J(0, 1, 0)
		colidx_in = J(0, 1, 0)
		edgeid_in = J(0, 1, 0)
	}

	sparse_built = `True'
}

/*
	Builds the CSC-style reverse (in-neighbor) index from the forward CSR's
	own row labels (`rowidx`, one source-node label per stored entry).
	`edgeid_in` points back into colidx/cweight rather than duplicating
	weights, so a forward-index rebuild can never desync it from the
	reverse one.
*/
void `NWdef'::build_reverse_index(real matrix rowidx, real scalar nnz){
	real matrix perm, sorted_target
	real scalar n

	n = get_nodes()

	if (nnz == 0){
		rowptr_in = J(n + 1, 1, 1)
		colidx_in = J(0, 1, 0)
		edgeid_in = J(0, 1, 0)
		return
	}

	// Mata's order() does NOT keep the input order of tied keys, so ordering by
	// the target alone left each node's in-neighbors in an arbitrary,
	// session-dependent order. A single combined key (target, then source;
	// exact as a double for n < 9e7) gives ascending sources per target.
	perm = order(colidx :* (n + 1) :+ rowidx[.,1], 1)
	colidx_in = rowidx[perm,1]
	edgeid_in = perm
	sorted_target = colidx[perm,1]

	rowptr_in = nw_rowptr(sorted_target, n)
}

void `NWdef'::ensure_sparse_built(){
	if (sparse_built != `True'){
		build_sparse_index()
	}
}

/*
	Builds the deferred in-neighbor index (see rev_pending) from the stored ties.
*/
void `NWdef'::ensure_reverse_built(){
	real colvector rowidx

	if (rev_pending != 1) return
	ensure_sparse_built()
	if (rev_pending != 1) return
	rowidx = csr_rows()
	rev_pending = 0
	build_reverse_index(rowidx, rows(colidx))
}

/*
	Marks the sparse cache stale. Public, for the (few) callers outside this
	class that mutate `edge' by writing through the get_matrix() pointer
	directly rather than through an NWdef mutator method - e.g. nwreplace.ado.
*/
void `NWdef'::invalidate_sparse(){
	sparse_built = `False'
}

/*
	Genuinely sparse-native construction: builds the CSR/CSC index directly
	from an edge triplet list (ego, alter, weight - all length-nnz
	colvectors, 1-indexed against the network's existing node count) and
	NEVER allocates the N x N `edge' matrix. Node identity/count/names must
	already be set (via create()/create_by_name(), same precondition as
	set_edge()). `edge' is left as an empty placeholder and
	`edge_dense_built' is set false, so any later call that genuinely needs
	the dense matrix (get_matrix() et al.) materializes it on demand -
	see ensure_dense_built() - rather than never being able to get one.

	This is the actual fix for the O(N^2) creation bottleneck identified in
	this session's architecture report (nwfromedge.ado's make_matrix(),
	which unconditionally allocates J(nodes,nodes,0) regardless of edge
	count): a caller with a triplet list can build a network here in
	O(nnz log nnz) time and O(nnz) memory, full stop.

	Ego/alter are expected pre-mapped to dense 1..n node ids (exactly what
	nwfromedge.ado's existing node-id dictionary stage already produces,
	before it hands off to the dense make_matrix() helper today - that
	mapping stage is unaffected and fully reusable, per the architecture
	report).
*/
void `NWdef'::set_edge_from_triplets(real matrix ego, real matrix alter, real matrix weight, real scalar directed){
	real scalar n, nnz, sorted
	real matrix sorted_ego, keep
	real colvector key, ordk, sk

	n = get_nodes()
	isdirect = directed

	// BUGFIX: none of this method's three callers (nwfromedge.ado,
	// nw2project.ado, nwattime.ado) ever set `isselfloop' BEFORE calling
	// this method - nwfromedge.ado calls set_selfloop(0) only AFTER
	// (see its own comment there, now stale), and the other two never
	// call it at all - so `isselfloop' was still at Mata's missing-
	// scalar default here, not a clean 0/1. Defaulting it to this
	// class's own documented "no self-loops unless explicitly
	// requested" policy (matching nwset.ado's own mat()-path default)
	// makes the filter below actually fire regardless of call order.
	if (isselfloop == .) isselfloop = 0

	// A stored weight of exactly 0 means "no tie" everywhere else in
	// this class (every dense `edge' matrix is J(n,n,0)-initialized, so
	// an unset cell already reads as 0, and get_arcs_count()/
	// get_edges_count() both explicitly exclude *e==0 cells). The old
	// dense make_matrix() path (removed with nwfromedge.ado's sparse-
	// native rewiring) got this convention for free, since writing a 0
	// into an already-zero cell is a no-op; a sparse index has no such
	// implicit background value, so a zero-weight triplet must be
	// dropped explicitly here or it becomes a real stored tie instead
	// of the "no tie" every other accessor assumes (confirmed via
	// nwcomponents' own regression test: a value-0 edgelist row was
	// silently keeping an otherwise-isolated node connected until this
	// filter was added).
	//
	// BUGFIX: a self-loop (ego==alter) row survived this filter
	// untouched even when isselfloop==0 - unlike the dense edge-matrix
	// path (set_selfloop()/ensure_dense_built() both blank the diagonal
	// via `_diag(e,.)' when isselfloop==0), this sparse-native
	// construction path had NO equivalent exclusion, so a raw self-loop
	// row present in a real imported dataset's own edge list (e.g. an
	// actor rating/tying themselves in the source data) got baked
	// permanently into colidx/rowptr - has_edge()/neighbors() then
	// reported a phantom self-tie for that node FOREVER (surviving even
	// though get_matrix()/get_matrix_mod() correctly hid it once
	// materialized, since THAT path's own diagonal-blank runs fresh
	// every time from the clean, self-loop-filtered dense reconstruction
	// - the two representations silently disagreed). Found via a real
	// `nwwebuse glasgow' network: calculate_triadcensus() returned
	// fractional counts (e.g. 14.667 instead of an integer) for the
	// triad categories built on connected_neighbors(), because Pass B's
	// hub/neighbor enumeration treated a node as tied to itself,
	// corrupting its own canonicalization logic - traced by comparing
	// has_edge(i,i) (true, wrongly) against the dense matrix's own
	// diagonal (correctly 0) and confirming a forced invalidate_sparse()
	// + rebuild fixed it, before finding the actual root cause here.
	// Duplicate (ego,alter) rows collapse to ONE tie, the last row in the
	// input winning - the value a cell-by-cell fill of a dense matrix
	// would have ended with.  This runs before the zero/self-loop filter
	// below so that "5 then 0" still means "no tie", as it did densely.
	// The rows come out sorted by (ego, alter), so the CSR rows are always
	// sorted ascending by node index (order() alone does not keep the
	// input order of equal keys, hence the row number as 2nd sort key
	// when, and only when, duplicates exist).
	if (rows(ego) > 0){
		key = ego :* (n + 1) :+ alter
		// a list that already comes in strictly ascending (ego, alter) order (what the kernels, nwfromedge after
		// nw_triplets_lastwins() and symmetrize_sparse() hand over) has no duplicates and the sort would return
		// the identity permutation: skip it (the sort of 11 million cells cost 8 s)
		sorted = 1
		if (rows(key) > 1) sorted = all(key[|2 \ rows(key)|] :> key[|1 \ rows(key)-1|])
		if (!sorted){
			ordk = order(key, 1)
			sk = key[ordk]
			if (rows(sk) > 1){
				if (any(sk[2::rows(sk)] :== sk[1::rows(sk)-1])){
					ordk = order((key, (1::rows(key))), (1, 2))
					sk = key[ordk]
					ordk = ordk[selectindex((sk[1::rows(sk)-1] :!= sk[2::rows(sk)]) \ 1)]
				}
			}
			ego = ego[ordk,1]
			alter = alter[ordk,1]
			weight = weight[ordk,1]
		}

		keep = (weight :!= 0) :& (isselfloop :== 1 :| ego :!= alter)
		if (!all(keep)){
			keep = selectindex(keep)
			ego = ego[keep,1]
			alter = alter[keep,1]
			weight = weight[keep,1]
		}
	}
	nnz = rows(ego)

	edge = J(0,0,0)
	edge_dense_built = `False'

	if (nnz == 0){
		rowptr = J(n+1,1,1)
		colidx = J(0,1,0)
		cweight = J(0,1,0)
	}
	else {
		sorted_ego = ego
		colidx = alter
		cweight = weight
		rowptr = nw_rowptr(sorted_ego, n)
	}

	rowptr_in = J(0, 1, 0)
	colidx_in = J(0, 1, 0)
	edgeid_in = J(0, 1, 0)
	// the in-neighbor index of a directed network is built when something asks for it (ensure_reverse_built())
	rev_pending = (isdirect & nnz > 0)

	// The valued flag is fixed when a network is created (by the command that creates it) and is not
	// re-derived from the values afterwards: a valued network stays valued, whatever its values are
	// (even all 1).  Only a network that is not flagged valued becomes valued when ties with a value
	// other than 0 and 1 appear in it (a transformation that creates values).
	if (nnz > 0){
		if (isvalued != `True') isvalued = any((weight :< .) :& (weight :!= 0) :& (weight :!= 1))
	}
	else if (isvalued != `True') {
		isvalued = `False'
	}

	sparse_built = `True'
}

/*
	Materializes `edge' from the sparse triplet store on first demand,
	guarded against accidentally allocating an unreasonably large dense
	matrix (nw_max_dense_nodes, from unw_defs.ado - a network built
	sparse-natively and queried only through sparse-native accessors never
	hits this at all). Called from every get_matrix*() accessor, so every
	existing dense-matrix-consuming command keeps working unchanged on a
	sparse-natively-built network up to that size limit, with a clear error
	instead of silently exhausting memory beyond it - the compatibility
	strategy from this session's architecture report.
*/
void `NWdef'::ensure_dense_built(){
	real matrix e
	real scalar n, i

	if (edge_dense_built != `False'){
		return
	}

	n = get_nodes()
	if (n > `nw_max_dense_nodes'){
		error_handle("Network `" + get_name() + "' has " + strofreal(n) + " nodes; materializing a dense " + strofreal(n) + "x" + strofreal(n) + " matrix would require approximately " + strofreal(round((n*n*8/1024^3)*100)/100) + " GB and has been refused. Use a sparse-native command (neighbors(), degree(), calculate_components(), etc.) instead, which never requires the dense matrix.", `errDenseTooLarge')
	}

	ensure_sparse_built()
	e = J(n, n, 0)
	for (i = 1; i <= n; i++){
		if (rowptr[i+1] > rowptr[i]){
			e[i, colidx[|rowptr[i],1 \ rowptr[i+1]-1,1|]'] = cweight[|rowptr[i],1 \ rowptr[i+1]-1,1|]'
		}
	}
	if (isselfloop == 0){
		_diag(e, .)
	}
	// swap, not a copy: the temporary matrix e and `edge' together would hold two n x n matrices
	swap(edge, e)
	edge_dense_built = `True'
}

/*
	Neighbors of node i. For undirected networks `edge` is already stored
	symmetrically, so the out-CSR alone already lists every neighbor -
	directed and undirected networks share this one accessor.
*/
real matrix `NWdef'::neighbors(real scalar i){
	ensure_sparse_built()
	if (rowptr[i+1] > rowptr[i]){
		return(colidx[|rowptr[i],1 \ rowptr[i+1]-1,1|])
	}
	return(J(0,1,0))
}

real matrix `NWdef'::neighbors_in(real scalar i){
	ensure_sparse_built()
	if (!isdirect){
		return(neighbors(i))
	}
	if (rev_pending == 1) ensure_reverse_built()
	if (rowptr_in[i+1] > rowptr_in[i]){
		return(colidx_in[|rowptr_in[i],1 \ rowptr_in[i+1]-1,1|])
	}
	return(J(0,1,0))
}

real scalar `NWdef'::degree(real scalar i){
	ensure_sparse_built()
	return(rowptr[i+1] - rowptr[i])
}

real scalar `NWdef'::degree_in(real scalar i){
	ensure_sparse_built()
	if (!isdirect){
		return(degree(i))
	}
	if (rev_pending == 1) ensure_reverse_built()
	return(rowptr_in[i+1] - rowptr_in[i])
}

real scalar `NWdef'::has_edge(real scalar i, real scalar j){
	ensure_sparse_built()
	if (rowptr[i+1] > rowptr[i]){
		return(sum(colidx[|rowptr[i],1 \ rowptr[i+1]-1,1|] :== j) > 0)
	}
	return(0)
}

real scalar `NWdef'::edge_weight(real scalar i, real scalar j){
	real matrix idx

	ensure_sparse_built()
	if (rowptr[i+1] > rowptr[i]){
		idx = selectindex(colidx[|rowptr[i],1 \ rowptr[i+1]-1,1|] :== j)
		// selectindex() of a column condition without a match is a 0 x 1 matrix (cols() is 1): count the elements
		if (rows(idx) * cols(idx) > 0){
			return(cweight[rowptr[i] + idx[1] - 1, 1])
		}
	}
	return(0)
}

/*
	Sparse-native edge enumeration: source, target, weight - one row per
	stored entry, O(nnz). Not wired into any command yet (see get_edgelist()
	for the existing O(N^2) dense-scan version consumed by nwtoedge today).
*/
real matrix `NWdef'::edgelist(){
	real matrix out
	real scalar n, i, nnz

	ensure_sparse_built()
	n = get_nodes()
	nnz = rows(colidx)
	out = J(nnz, 3, 0)
	for (i = 1; i <= n; i++){
		if (rowptr[i+1] > rowptr[i]){
			out[|rowptr[i],1 \ rowptr[i+1]-1,1|] = J(rowptr[i+1]-rowptr[i], 1, i)
		}
	}
	if (nnz > 0){
		out[.,2] = colidx
		out[.,3] = cweight
	}
	return(out)
}

/*
	Sparse-native replacement for nwissymmetric.ado's own dense
	issymmetric(*get_matrix()) check (via nwtomata's full O(n^2)
	materialization) - a network is symmetric iff, for every stored
	directed edge (i,j,w), the reverse edge (j,i) also exists with the
	identical weight. O(m) edges checked, each an O(degree) sparse
	lookup (has_edge()/edge_weight() scan just j's own row), instead of
	materializing and scanning a full dense n-by-n matrix - confirmed
	as one of the `nwtomata'-dependent family flagged in
	docs/PERFORMANCE_BENCHMARKS.md (harmonisation unit 103) as excluded
	from the n=10,000 benchmark tier entirely. Short-circuits on the
	first asymmetric edge found, so an obviously-asymmetric large
	network returns almost immediately rather than paying for a full
	scan.
*/
real scalar `NWdef'::check_issymmetric(){
	real matrix el
	real scalar k, m

	el = edgelist()
	m = rows(el)
	for (k=1; k<=m; k++){
		if (!has_edge(el[k,2], el[k,1])) return(0)
		if (edge_weight(el[k,2], el[k,1]) != el[k,3]) return(0)
	}
	return(1)
}

/*
	edge_weight_row(i): i's own out-edge weights as a plain row vector
	(same values edge_weight(i,Ni[k]) would give for each of i's own
	neighbors) - a small helper so calculate_burt() above can compute
	outdeg[i] via a single sum() instead of its own loop.
*/
real rowvector `NWdef'::edge_weight_row(real scalar i){
	real matrix Ni
	real rowvector w
	real scalar k

	Ni = neighbors(i)
	w = J(1, rows(Ni), 0)
	for (k=1; k<=rows(Ni); k++) w[k] = edge_weight(i, Ni[k])
	return(w)
}

/*
	Sparse-native replacement for nwburt.ado's own dyadicredundancy()/
	dyadicconstraint()/hierarchy() (file-scope Mata in nwburt.ado),
	which compute Burt's (1992) effective size/efficiency/constraint/
	hierarchy via two FULL n-by-n matrix products (net*net, p*p) after
	materializing the whole network via nwtomata - O(n^3) regardless of
	sparsity, confirmed as one of the `nwtomata'-dependent family
	flagged in docs/PERFORMANCE_BENCHMARKS.md as excluded from the
	n=10,000 benchmark tier. Both matrix products get immediately
	element-wise multiplied by the (sparse) tie matrix itself right
	afterward (dyadred/dyadcon are only ever nonzero where an actual
	tie (i,j) exists - Burt's own constraint is defined per EXISTING
	relationship, not for arbitrary pairs), so only the (i,j) entries
	where a real tie exists are ever used - computed here directly via
	a nested loop over each node's own OUT-neighborhood (the same
	"local induced subgraph" idiom already established for
	calculate_clustering()/calculate_brokerage() above), O(sum of
	out-degree^2) instead of O(n^3): for a bounded-degree sparse graph
	this is close to linear in node count, not cubic.

	Returns an n x 4 matrix (effsize, efficiency, constraint,
	hierarchy), matching nwburt.ado's own generate() column order
	exactly. Does not compute the dyadic-level redundancy/constraint
	NETWORKS nwburt's own dyadredundancy()/dyadconstraint() options can
	optionally save - those remain on the original dense path (a
	disclosed, deliberate scope limit: they are an opt-in, far less
	commonly used feature, and building a new dyadic NETWORK output is
	a different problem from summarizing it per node).
*/
real matrix `NWdef'::calculate_burt(){
	real scalar n, i, j, k, q, outdeg_i, wij, wiq, wqj, net2ij, p2ij, pij, cij
	real matrix Ni, outdeg, effsize, efficiency, constraint, hierarchy_out
	real matrix dyadred_sum, dyadcon_sum, avgc, z, hh, mm

	n = get_nodes()
	outdeg = J(n,1,0)
	for (i=1; i<=n; i++) outdeg[i,1] = sum(edge_weight_row(i))

	dyadred_sum = J(n,1,0)
	dyadcon_sum = J(n,1,0)
	for (i=1; i<=n; i++){
		Ni = neighbors(i)
		outdeg_i = outdeg[i,1]
		if (outdeg_i == 0 | rows(Ni) == 0) continue
		for (j=1; j<=rows(Ni); j++){
			wij = edge_weight(i, Ni[j])
			net2ij = 0
			p2ij = 0
			for (q=1; q<=rows(Ni); q++){
				if (Ni[q] == Ni[j]) continue
				wiq = edge_weight(i, Ni[q])
				if (has_edge(Ni[q], Ni[j])){
					wqj = edge_weight(Ni[q], Ni[j])
					net2ij = net2ij + wiq*wqj
					if (outdeg[Ni[q],1] > 0) p2ij = p2ij + (wiq/outdeg_i)*(wqj/outdeg[Ni[q],1])
				}
			}
			pij = wij/outdeg_i
			cij = pij + p2ij
			dyadred_sum[i,1] = dyadred_sum[i,1] + wij*(net2ij/outdeg_i)
			dyadcon_sum[i,1] = dyadcon_sum[i,1] + wij*(cij^2)
		}
	}

	effsize = outdeg - dyadred_sum
	efficiency = effsize :/ outdeg
	_editmissing(efficiency, 0)
	constraint = dyadcon_sum

	// hierarchy: identical vector-level formula to nwburt.ado's own
	// file-scope hierarchy() function, operating on outdeg/constraint
	// directly instead of rowsum()s of dense dc/net matrices - the
	// two are the same quantities, just derived sparsely above.
	avgc = constraint :/ outdeg
	z = J(n,1,0)
	for (i=1; i<=n; i++){
		Ni = neighbors(i)
		if (outdeg[i,1] == 0 | rows(Ni) == 0) continue
		for (j=1; j<=rows(Ni); j++){
			wij = edge_weight(i, Ni[j])
			// recompute this (i,j)'s own dyadic constraint value (cij)
			// the same way as above - kept as a second, independent
			// pass for clarity matching the original's own separate
			// dc-then-hierarchy(net,dc) two-step structure, at the
			// (small, sparse) cost of repeating the inner O(degree)
			// loop once more.
			net2ij = 0
			p2ij = 0
			for (q=1; q<=rows(Ni); q++){
				if (Ni[q] == Ni[j]) continue
				wiq = edge_weight(i, Ni[q])
				if (has_edge(Ni[q], Ni[j])){
					wqj = edge_weight(Ni[q], Ni[j])
					if (outdeg[Ni[q],1] > 0) p2ij = p2ij + (wiq/outdeg[i,1])*(wqj/outdeg[Ni[q],1])
				}
			}
			pij = wij/outdeg[i,1]
			cij = wij*((pij+p2ij)^2)
			// matches the original's own "z = rowsum(net :* (dc:/avgc)
			// :* log(dc:/avgc))" EXACTLY, including its own extra `net'
			// factor beyond the one already inside dc itself (dc_ij =
			// net_ij*(p_ij+p2_ij)^2) - for a binary network net_ij is
			// idempotent under multiplication so this is invisible
			// there, but a VALUED network's own net_ij^2 term is a real
			// property of the already-shipped formula, not something to
			// silently "fix" as part of a pure performance rewrite.
			if (cij > 0 & avgc[i,1] > 0) z[i,1] = z[i,1] + wij*cij*(ln(cij/avgc[i,1]))/avgc[i,1]
		}
	}
	hierarchy_out = z :/ (outdeg :* ln(outdeg))
	_editmissing(hierarchy_out, 1)
	mm = (outdeg :== 0)
	_editvalue(mm, 1, .)
	hierarchy_out = hierarchy_out :+ mm

	return((effsize, efficiency, constraint, hierarchy_out))
}

/*
	Sparse-native replacement for nwconstraint.ado's own dense
	constraint() function (net*net, an O(n^3) matrix product) - the
	dyadic constraint matrix's only nonzero entries are direct ties
	(p_ij) and 2-hop paths through a shared neighbor q (p_iq*p_qj),
	so it can be built directly by walking each node's own
	neighborhood, O(sum of degree^2), same idiom as calculate_burt()
	above. Still returns a full dense n-by-n matrix (this command's
	own documented output shape is the full dyadic network, unlike
	nwburt's per-node summary) - this removes the O(n^3) COMPUTE cost
	only, not the O(n^2) memory of the result itself, which is
	inherent to what this command returns.
	NOTE: this is nwconstraint.ado's OWN constraint() formula
	(c_ij = (p_ij+p2_ij)^2, no extra tie-weight factor) - a different,
	independently-documented quantity from calculate_burt()'s own
	dyadicconstraint()-style per-edge term above (which does carry an
	extra net_ij factor); the two are not interchangeable, matching
	nwconstraint.ado's own help file's explicit warning that summing
	its output is not equivalent to nwburt's aggregate.
*/
real matrix `NWdef'::calculate_constraint_dyadic(){
	real scalar n, i, j, k, q, outdeg_i, wiq, piq
	real matrix Ni, Nq, outdeg, c

	n = get_nodes()
	outdeg = J(n,1,0)
	for (i=1; i<=n; i++) outdeg[i,1] = sum(edge_weight_row(i))

	c = J(n,n,0)
	for (i=1; i<=n; i++){
		Ni = neighbors(i)
		outdeg_i = outdeg[i,1]
		if (outdeg_i == 0 | rows(Ni) == 0) continue

		for (j=1; j<=rows(Ni); j++) c[i,Ni[j]] = c[i,Ni[j]] + edge_weight(i,Ni[j])/outdeg_i

		for (k=1; k<=rows(Ni); k++){
			q = Ni[k]
			if (outdeg[q,1] == 0) continue
			wiq = edge_weight(i,q)
			piq = wiq/outdeg_i
			Nq = neighbors(q)
			for (j=1; j<=rows(Nq); j++) c[i,Nq[j]] = c[i,Nq[j]] + piq*(edge_weight(q,Nq[j])/outdeg[q,1])
		}
	}

	c = c :* c
	_diag(c, 0)
	return(c)
}

/*
	The same dyadic constraint as calculate_constraint_dyadic() above, as a list of the cells that are not zero
	(ego, alter, value), without the n x n matrix. A cell is not zero only for a direct tie or a two-step path, so
	the list has about sum(degree^2) rows. Built from the stored ties row by row; the values equal the dense ones
	up to the order of summation (1e-15).
*/
real matrix `NWdef'::calculate_constraint_triplets(){
	real scalar n, i, q, k, a, b, ni, pos, total, p, qq
	real colvector w, outdeg, cnt, bound, cc, vv, cu, vs, o, ok
	real matrix T, info

	n = get_nodes()
	ensure_sparse_built()
	w = cweight
	_editmissing(w, 0)
	cnt = rowptr[|2 \ n+1|] - rowptr[|1 \ n|]
	outdeg = J(n, 1, 0)
	for (i = 1; i <= n; i++) {
		if (cnt[i] > 0) outdeg[i] = sum(w[|rowptr[i] \ rowptr[i+1]-1|])
	}
	// an upper bound of the rows: the direct ties plus the two-step paths
	bound = cnt
	for (i = 1; i <= n; i++) {
		if (cnt[i] > 0) bound[i] = cnt[i] + sum(cnt[colidx[|rowptr[i] \ rowptr[i+1]-1|]])
	}
	total = sum(bound)
	T = J(total, 3, .)
	pos = 0
	for (i = 1; i <= n; i++) {
		ni = cnt[i]
		if (ni == 0 | outdeg[i] == 0) continue
		a = rowptr[i]
		b = rowptr[i+1] - 1
		cc = colidx[|a \ b|]
		vv = w[|a \ b|] :/ outdeg[i]
		for (k = a; k <= b; k++) {
			q = colidx[k]
			if (outdeg[q] == 0 | cnt[q] == 0) continue
			cc = cc \ colidx[|rowptr[q] \ rowptr[q+1]-1|]
			vv = vv \ (w[k] / outdeg[i]) :* w[|rowptr[q] \ rowptr[q+1]-1|] :/ outdeg[q]
		}
		o = order(cc, 1)
		cc = cc[o]
		vv = vv[o]
		info = panelsetup(cc, 1)
		cu = cc[info[., 1]]
		vs = panelsum(vv, info)
		ok = nw_which((cu :!= i) :& (vs :!= 0))
		p = rows(ok)
		if (p == 0) continue
		T[|pos+1, 1 \ pos+p, 3|] = (J(p, 1, i), cu[ok], vs[ok] :* vs[ok])
		pos = pos + p
	}
	if (pos == 0) return(J(0, 3, 0))
	return(T[|1, 1 \ pos, 3|])
}

void `NWdef'::permute(){
	real matrix perm
	real colvector inv, md, idx
	real matrix el
	real scalar wasvalued, mm
	// a two-mode network is permuted within its modes: the node labels of the mode-1 nodes are shuffled among the
	// mode-1 positions and those of the mode-2 nodes among the mode-2 positions, so that no tie ever joins two
	// nodes of the same mode (a joint permutation of all nodes would; R: tnet::rg_reshuffling_tm keeps the modes)
	if (is2mode == 1){
		md = strtoreal(get_modes())'
		perm = (1::get_nodes())
		for (mm = 1; mm <= 2; mm++){
			idx = selectindex(md :== mm)
			if (rows(idx) > 1) perm[idx] = idx[unorder(rows(idx))]
		}
		set_edge((*get_matrix())[perm, perm])
		return
	}
	perm = unorder(get_nodes())
	// a network held as stored ties only is permuted tie by tie: the tie (u,v) of the old network is the tie
	// (inv[u], inv[v]) of the new one, where inv undoes perm; the dense route needs two n x n matrices
	if (edge_dense_built == `False' & is2mode != 1){
		inv = J(get_nodes(), 1, .)
		inv[vec(perm)] = (1::get_nodes())
		el = edgelist()
		wasvalued = isvalued
		set_edge_from_triplets(inv[el[.,1]], inv[el[.,2]], el[.,3], isdirect)
		isvalued = wasvalued
		return
	}
	set_edge((*get_matrix())[perm, perm])
}

/*
	Tie-swap null model of a two-mode network (Maslov-Sneppen; R: bipartite::swap.web, tnet::rg_reshuffling_tm
	keeps the degrees too): `nswap' attempts, each takes two ties (a,b) and (c,d) at random and replaces them by
	(a,d) and (c,b) unless one of those exists already.  Both degree sequences, the number of ties and the tie
	values (carried along) are preserved; no tie ever joins two nodes of the same mode.  Returns nothing; the
	number of swaps that took place is stored in swaps_done.
*/
void `NWdef'::permute_swap(real scalar nswap){
	real matrix T, e
	real colvector md
	real scalar m, t, r1, r2, a, b, c, d, w1, w2, k

	if (is2mode != 1) _error(3498, "the tie-swap null model needs a two-mode network")
	ensure_dense_built()
	md = strtoreal(get_modes())'
	e = edge
	T = J(0, 3, 0)
	k = get_nodes()
	// the ties between the modes (mode 1 to mode 2)
	T = edgelist()
	T = select(T, (md[T[., 1]] :== 1) :& (md[T[., 2]] :== 2) :& (T[., 3] :< .) :& (T[., 3] :!= 0))
	m = rows(T)
	if (m < 2) return
	for (t = 1; t <= nswap; t++){
		r1 = ceil(uniform(1, 1) * m)
		r2 = ceil(uniform(1, 1) * m)
		if (r1 == r2) continue
		a = T[r1, 1]; b = T[r1, 2]; w1 = T[r1, 3]
		c = T[r2, 1]; d = T[r2, 2]; w2 = T[r2, 3]
		if (a == c | b == d) continue
		if (e[a, d] != 0 & e[a, d] < .) continue
		if (e[c, b] != 0 & e[c, b] < .) continue
		e[a, b] = 0; e[b, a] = 0
		e[c, d] = 0; e[d, c] = 0
		e[a, d] = w1; e[d, a] = w1
		e[c, b] = w2; e[b, c] = w2
		T[r1, .] = (a, d, w1)
		T[r2, .] = (c, b, w2)
	}
	set_edge(e)
}

/*
	Sparse-native replacement for the old dense matrix-power loop
	(temp = temp * temp2, up to n times, O(n^3) per iteration). Seeds the
	BFS frontier from `ego''s own out-neighbors at distance 1, WITHOUT
	pre-marking `ego' itself as visited - this is deliberate, not an
	oversight: the old matrix-power version returns the length of the
	shortest CYCLE back to `ego' when ego==alter (confirmed via direct
	probe: calculate_distance_pair(i,i) on a network with a genuine
	2-cycle through i returns 2, not 0), and seeding from `ego''s
	neighbors rather than `ego' itself reproduces that exactly for both
	ego==alter and ego!=alter without a special case. Respects
	directedness natively via neighbors() (forward/out only - undirected
	ties are already stored symmetrically, see neighbors()'s own
	comment). O(V+E) with early exit once `alter' is found, instead of
	the old O(n^4) worst case.
*/
real scalar `NWdef'::calculate_distance_pair(real scalar ego, real scalar alter){
	real matrix dist, queue, newqueue, nb
	real scalar n, d, i, cur

	n = get_nodes()
	dist = J(n,1,.)
	queue = neighbors(ego)
	d = 1

	while (rows(queue) > 0 & d <= n){
		newqueue = J(0,1,0)
		for (i = 1; i <= rows(queue); i++){
			cur = queue[i,1]
			if (dist[cur,1] == .){
				dist[cur,1] = d
				if (cur != alter){
					nb = neighbors(cur)
					newqueue = newqueue \ nb
				}
			}
		}
		if (dist[alter,1] != .) break
		queue = newqueue
		d = d + 1
	}
	if (dist[alter,1] != .) return(dist[alter,1])
	return(-1)
}

/*
	Sparse-native, unweighted (hop-count) single-source distances from
	`source' via forward BFS over neighbors() - replaces Brute_dist()'s
	O(n^4)-worst-case matrix-power-and-compare loop with O(V+E) per
	source. `source' itself is left missing on return (matching
	Brute_dist()'s own final "_editvalue(dist,0,.)" step, which turns
	every untouched/self cell to missing) - calculate_distances_bfs()
	below fixes that up per row.
*/
real matrix `NWdef'::bfs_hopdist_from(real scalar source){
	real matrix dist, nb, q
	real scalar n, head, tail, cur, k, nbn, nid

	// PERFORMANCE FIX (this unit): rebuilt the frontier on every BFS
	// level via "newqueue = newqueue \ nb" - repeated vertical matrix
	// concatenation, which reallocates and copies the whole growing
	// vector on every append. A level with a large frontier (routine
	// for a random sparse graph, where most nodes are discovered within
	// 2-3 hops) made this effectively quadratic in that level's own
	// size, not the O(n+m) the surrounding algorithm was designed for -
	// confirmed as the actual cause of nwgeodesic/nwcloseness not
	// completing at n=10,000 in a reasonable time (docs/PERFORMANCE_
	// BENCHMARKS.md), not a memory blow-up (RSS stayed flat while CPU
	// stayed pegged during direct observation). Replaced with the
	// standard array-based-queue BFS: a single preallocated length-n
	// vector (a node is enqueued at most once, so n is always enough
	// room) with a read pointer and a write pointer, no reallocation at
	// any point. Produces identical distances to the original
	// level-by-level formulation - verified directly against it (kept,
	// unmodified, as a git-history reference oracle) across many random
	// graphs before trusting this.
	n = get_nodes()
	dist = J(n,1,.)
	dist[source,1] = 0
	q = J(n,1,0)
	head = 1
	tail = 1
	q[tail,1] = source
	tail++

	while (head < tail){
		cur = q[head,1]
		head++
		nb = neighbors(cur)
		nbn = rows(nb)
		for (k=1; k<=nbn; k++){
			nid = nb[k,1]
			if (dist[nid,1] == .){
				dist[nid,1] = dist[cur,1] + 1
				q[tail,1] = nid
				tail++
			}
		}
	}
	dist[source,1] = .
	return(dist)
}

/*
	Sparse-native all-pairs unweighted distance matrix - replaces
	Brute_dist(*get_matrix_unvalued()) in calculate_distances()'s
	"brute" branch. Diagonal missing, matching Brute_dist()'s own
	convention (verified via direct probe against the prior dense
	implementation on hand-built undirected/directed/disconnected
	networks).
*/
real matrix `NWdef'::calculate_distances_bfs(){
	real matrix D
	real scalar n, i

	n = get_nodes()
	D = J(n, n, .)
	for (i = 1; i <= n; i++){
		D[i,.] = bfs_hopdist_from(i)'
	}
	return(D)
}

/*
	Sparse-native all-pairs weighted distance matrix via Dijkstra -
	replaces Dijkstra_dist(*get_matrix(), alpha) in calculate_distances()'s
	non-"brute" branch. Same linear-scan extract-min structure already
	established and certified for calculate_betweenness_weighted() above
	(Mata has no built-in priority queue/decrease-key) - precomputes a
	sparse adjacency/cost cache once via neighbors()/edge_weight() rather
	than rescanning a dense row per relaxation. Edge cost is
	edge_weight(u,v)^(-alpha), i.e. (1/weight)^alpha - the same
	weight-to-distance convention the old Dijkstra_dist() used (it
	inverted the whole matrix once up front, "Ginv = 1/G", then raised to
	alpha inside Dijkstra() itself; edge_weight(u,v)^(-alpha) is the
	identical quantity computed per edge instead of per whole matrix).
	Diagonal 0 (self-distance), matching Dijkstra_dist()'s own convention
	(it never revisits/blanks the source the way Brute_dist() does) -
	verified via direct probe against the prior dense implementation,
	including alpha=0 (every positive tie costs 1, i.e. unweighted) and
	alpha=1 (raw 1/weight per tie) on a directed valued network.
*/
real matrix `NWdef'::calculate_distances_dijkstra(real scalar alpha){
	real matrix adjacencyList, adjacencyCost, D, Dsrc, settled, nb
	real scalar n, m, k, idx, v, s, u, w, i, j, mindist

	n = get_nodes()
	adjacencyList = J(n, max((1, n-1)), .)
	adjacencyCost = J(n, max((1, n-1)), .)
	for (m = 1; m <= n; m++){
		nb = neighbors(m)
		k = 1
		for (idx = 1; idx <= rows(nb); idx++){
			v = nb[idx,1]
			if (v != m){
				adjacencyList[m,k] = v
				adjacencyCost[m,k] = edge_weight(m,v)^(-alpha)
				k++
			}
		}
	}

	D = J(n, n, .)
	for (s = 1; s <= n; s++){
		Dsrc = J(1, n, .)
		Dsrc[s] = 0
		settled = J(1, n, 0)
		for (i = 1; i <= n; i++){
			mindist = .
			u = 0
			for (j = 1; j <= n; j++){
				if (settled[j] == 0 & Dsrc[j] < . & (u == 0 | Dsrc[j] < mindist)){
					mindist = Dsrc[j]
					u = j
				}
			}
			if (u == 0) break
			settled[u] = 1
			for (j = 1; j <= sum(adjacencyList[u,.] :< .); j++){
				w = adjacencyList[u,j]
				if (settled[w]) continue
				if (Dsrc[w] == . | Dsrc[w] > Dsrc[u] + adjacencyCost[u,j]){
					Dsrc[w] = Dsrc[u] + adjacencyCost[u,j]
				}
			}
		}
		D[s,.] = Dsrc
	}
	return(D)
}

real matrix `NWdef'::calculate_distances(real scalar alpha, string scalar alg){
	if (alg == "brute"){
		// Native dispatch (docs/NATIVE_GRAPH_LIBRARIES.md follow-on):
		// falls back to the pure-Mata calculate_distances_bfs() whenever
		// no compiled plugin binary exists for the running platform,
		// the same graceful-degradation convention nwbetween.ado's own
		// dispatch already uses for calculate_betweenness_native().
		if (NativeGraphAvailable()){
			return(calculate_distances_bfs_native())
		}
		return(calculate_distances_bfs())
	}
	else {
		return(calculate_distances_dijkstra(alpha))
	}
}

/*
	Weighted (Dijkstra-based) generalization of calculate_betweenness()
	above - same Brandes' (2001) two-phase structure (single-source
	shortest-path-DAG discovery, then back-propagation of dependencies),
	generalized from unweighted BFS to weighted Dijkstra: a plain FIFO
	dequeue becomes a linear-scan extract-min over unsettled nodes (Mata
	has no built-in priority queue/decrease-key), and the unweighted
	hop-distance relaxation "D[w]==D[v]+1" becomes a real-valued
	"D[w]==D[v]+cost(v,w)". Edge cost is edge_weight(v,w)^(-alpha), i.e.
	(1/weight)^alpha - Opsahl, Agneessens and Skvoretz (2010, Social
	Networks 32(3), 245-251), the same tie-STRENGTH-to-distance
	convention calculate_distances_dijkstra()/nwgeodesic already use for
	exactly this reason (a stronger tie is a SHORTER effective distance,
	the opposite of treating the raw weight as a cost) - alpha=1: cost
	is 1/weight; alpha=0: every positive tie costs 1, i.e. unweighted.
	BUGFIX: this used to be edge_weight(v,w)^alpha (no negation) - the
	mathematical INVERSE of Opsahl's own definition and of this exact
	function's own header comment, which already (wrongly) claimed "the
	same alpha-exponent weight-to-distance convention this package
	already uses for calculate_distances()/nwgeodesic" while actually
	computing its opposite. Confirmed via direct hand-calculation on
	nwbetween.ado's own doc-header/cscripts test network (A-B=1, A-C=4,
	B-C=2, C-D=1, undirected): under the corrected 1/weight cost,
	cost(A,B) direct = 1/1 = 1, but cost(A,B) via C = 1/4 + 1/2 = 0.75 -
	CHEAPER, so the true shortest A-B path runs through C, putting C (a
	strongly-tied hub) correctly on the betweenness path it should be
	on. The old, wrong formula priced every direct tie as literally its
	own raw weight regardless of any stronger intermediary, silently
	favoring direct ties over cheaper indirect ones - exactly backwards
	from "a stronger tie means a shorter effective distance."
*/
real matrix `NWdef'::calculate_betweenness_weighted(real scalar alpha){
	real matrix adjacencyList, adjacencyCost, Cb, Stack, P, nP, S, D, Dd
	real matrix nb, settled
	real scalar m, k, n, s, v, j, w, idx, u, mindist, nn, cost, newd

	nn = get_nodes()
	adjacencyList = J(nn, nn-1, .)
	adjacencyCost = J(nn, nn-1, .)
	for (m=1; m<=nn; m++) {
		nb = neighbors(m)
		k=1
		for (idx=1; idx<=rows(nb); idx++) {
			n = nb[idx,1]
			if ( m!=n & edge_weight(m,n)>0){
				adjacencyList[m,k] = n
				adjacencyCost[m,k] = edge_weight(m,n)^(-alpha)
				k++
			}
		}
	}

	Cb=J(1,nn,0)

	for(s=1; s<=nn; s++) {
		Stack=J(1,0,.)
		P=J(nn,nn,.)
		nP=J(nn,1,1)
		S=J(1,nn,0)
		S[s]=1
		D=J(1,nn,.)
		D[s]=0
		settled=J(1,nn,0)

		for (m=1; m<=nn; m++) {
			mindist=.
			u=0
			for (j=1; j<=nn; j++) {
				if (settled[j]==0 & D[j]<. & (u==0 | D[j]<mindist)) {
					mindist=D[j]
					u=j
				}
			}
			if (u==0) break
			settled[u]=1
			v=u

			Stack=cols(Stack)? v,Stack : v
			for(j=1; j<=sum(adjacencyList[v,.]:<.);j++) {
				w=adjacencyList[v,j]
				cost=adjacencyCost[v,j]
				if (settled[w]) continue
				// path lengths are sums of 1/weight^alpha, so equal
				// lengths differ by rounding: compare with a relative
				// tolerance (as igraph does) instead of ==
				newd = D[v]+cost
				if(D[w]==. | D[w]-newd > 1e-10*newd) {
					D[w]=newd
					S[w]=0
					nP[w]=1
				}
				if(abs(D[w]-newd) <= 1e-10*newd) {
					S[w]=S[w]+S[v]
					P[w,nP[w]]=v; nP[w]=nP[w]+1
				}
			}
		}

		Dd=J(1,nn,0)

		while (cols(Stack)) {
			w=dequeue(Stack)

			for(j=1; j<nP[w]; j++) {
				v=P[w,j]
				Dd[v]=Dd[v]+(S[v]/S[w])*(1+Dd[w])
			}
			if (w!=s) Cb[w]=Cb[w]+Dd[w]
		}
	}

	if (!isdirect){
		Cb = Cb :/ 2
	}
	return(Cb')
}

real matrix `NWdef'::calculate_betweenness(){
	real matrix adjacencyList, Cb,Stack,P,nP, S, D, Queue, Dd
	real matrix nb
	real scalar m, k, n, s, v, j, w, idx

	// adjacencyList's own N x (N-1) shape is unchanged (still one row per
	// node, sized for the worst case) - only the O(N^2) dense-matrix scan
	// that used to populate it is replaced, with the sparse index instead.
	// The `>0' filter is preserved exactly: neighbors() includes any
	// nonzero, non-missing tie (so a negative tie, e.g. in a signed
	// network, would be included), so it's re-checked here per candidate
	// to match the original's positive-only semantics precisely.
	adjacencyList=J(get_nodes(),get_nodes()-1,.)
	for (m=1; m<=get_nodes(); m++) {
		nb = neighbors(m)
		k=1
		for (idx=1; idx<=rows(nb); idx++) {
			n = nb[idx,1]
			if ( m!=n & edge_weight(m,n)>0){
				adjacencyList[m,k++]=n
			}
		}
    }

	Cb=J(1,get_nodes(),0)
	
	for(s=1; s<=get_nodes(); s++) {
		Stack=J(1,0,.)
		P=J(get_nodes(),get_nodes(),.)
		nP=J(get_nodes(),1,1)
		S=J(1,get_nodes(),0)
		S[s]=1
		D=J(1,get_nodes(),-1)
		D[s]=0
		Queue=J(1,0,.)
		Queue=(cols(Queue)? Queue,s : s)
		while(cols(Queue)) {
			v=dequeue(Queue)
		
			Stack=cols(Stack)? v,Stack : v
			for(j=1; j<=sum(adjacencyList[v,.]:<.);j++) {
				w=adjacencyList[v,j]
				if(D[w]<0) {
					Queue=(cols(Queue)? Queue,w : w)
					D[w]=D[v]+1
				}
				if(D[w]==D[v]+1) {
					S[w]=S[w]+S[v]
					P[w,nP[w]]=v; nP[w]=nP[w]+1
				}     
			}	
		}
		
		Dd=J(1,get_nodes(),0)
		
		while (cols(Stack)) {
			w=dequeue(Stack)
  
			for(j=1; j<nP[w]; j++) {
				v=P[w,j]
				Dd[v]=Dd[v]+(S[v]/S[w])*(1+Dd[w])
			}
			if (w!=s) Cb[w]=Cb[w]+Dd[w]
		}
	}

	// BUGFIX (intentional, per user direction, separate from the sparse
	// migration): summing over every node as source visits each undirected
	// shortest path twice (once from each endpoint), doubling every score.
	// Standard practice - and what nwbetween.ado's own `standardize' formula
	// already assumes - is to halve for undirected networks.
	if (!isdirect){
		Cb = Cb :/ 2
	}
	return(Cb')
}

/*
	Native (C) graph-algorithm plugin dispatcher (harmonisation unit 95,
	docs/CERTIFICATION.md; feasibility background in
	docs/NATIVE_GRAPH_LIBRARIES.md - the evidence-based conclusion there
	is a bespoke C kernel for specific interpreter-overhead-bound
	algorithms, not adoption of a third-party graph library; see
	native/nwgraph.c's own header for the full account). Deliberately
	mirrors unw_ergm.do's own ErgmNativeInstallDir()/
	ErgmNativePluginSubdir()/ErgmNativePluginPath()/ErgmNativeAvailable()
	pattern exactly (same platform-detection logic, same graceful-
	fallback contract - never errors, only ever returns 0/"" when a
	platform's own plugin binary is absent), generalized here to live in
	unw_core.do (rather than duplicated per calling command) since more
	than one future native graph kernel can share this single dispatcher
	and the one shared `nwgraph.plugin`/`nwgraph_unix.plugin` binary -
	unlike nwergm's own ErgmNative* functions, which only ever needed to
	locate exactly one plugin name and were never generalized.
*/
/*
	TWO genuinely different lookup strategies are needed (harmonisation
	2026-09-02, docs/CERTIFICATION.md - see unw_ergm.do's own
	ErgmNativePluginPath() for the full account), tried in order:
	 (1) `findfile()` on the platform-specific basename alone - what
	     actually finds the plugin after a real `net install`, which
	     flattens every package "f" line into
	     PLUS/<firstletter-of-basename>/<basename>, discarding any
	     declared subdirectory entirely. Distinct per-platform basenames
	     (macOS and Windows used to share the bare "nwgraph.plugin"
	     name; only Unix had its own "_unix" suffix) are exactly what
	     let this same flat PLUS folder hold all three platforms'
	     binaries at once without collision.
	 (2) a manually-constructed path relative to nwset.ado's own
	     directory, `lib/plugins/<os>/<name>' - unreachable after a real
	     net install (per (1) above) but still needed for a raw git
	     checkout (`adopath ++ <repo-root>`): `findfile()` does not
	     search subdirectories of a plain adopath entry, so the nested
	     lib/plugins/<os>/ layout the repo itself uses is invisible to
	     strategy (1) alone.
*/
string scalar NativeGraphInstallDir(){
	string scalar full, dir, fn

	full = findfile("nwset.ado")
	if (full == "") return("")
	pathsplit(full, dir, fn)
	return(dir)
}

/*
	The platform the native binaries are built for: "windows", "macos" or "unix".
	Console Stata on macOS (stata-mp in a terminal) reports c(os) = "Unix",
	but c(machine_type) still starts with "Mac" (3.20.1: the console looked
	for the Linux plugin and viewer and found none).
*/
string scalar NwNativePlatform(){
	string scalar os

	os = st_global("c(os)")
	if (os == "Windows") return("windows")
	if (os == "MacOSX") return("macos")
	if (substr(st_global("c(machine_type)"), 1, 3) == "Mac") return("macos")
	return("unix")
}

string scalar NativeGraphPluginSubdir(){
	string scalar os

	os = NwNativePlatform()
	return(os)
}

string scalar NativeGraphPluginFilename(){
	string scalar os

	os = NwNativePlatform()
	return("nwgraph_" + os + ".plugin")
}

string scalar NativeGraphPluginPath(){
	string scalar fname, found, dir

	fname = NativeGraphPluginFilename()
	found = findfile(fname)
	if (found != "") return(found)

	dir = NativeGraphInstallDir()
	if (dir == "") return("")
	return(pathjoin(pathjoin(dir, "lib"),
		pathjoin("plugins", pathjoin(NativeGraphPluginSubdir(), fname))))
}

real scalar NativeGraphAvailable(){
	string scalar p

	p = NativeGraphPluginPath()
	if (p == "") return(0)
	return(fileexists(p))
}

/*
	Locates the platform-specific nwedit_viewer binary - a standalone
	native GUI executable, not a Stata plugin (no SPI/callback into Stata
	needed, just "open a chromeless window showing this local HTML file"),
	built by .github/workflows/build-plugins.yml alongside the SPI-based
	plugins and shipped in the same lib/plugins/{macos,unix,windows}/
	directories for consistency, even though it isn't itself a plugin.
	nwplot.ado's `interactive` option uses this as its preferred launch
	path (via `winexec`, which is non-blocking on Windows/Mac/Unix(GUI)),
	falling back to `view browse` when NweditViewerAvailable() is false -
	same "return 0, never error, caller decides what to do" contract as
	NativeGraphAvailable() above, reusing NativeGraphInstallDir() directly
	rather than a third copy of the same install-dir lookup.
*/
string scalar NweditViewerSubdir(){
	string scalar os

	os = NwNativePlatform()
	return(os)
}

/*
	macOS and Unix binaries used to share the bare "nwedit_viewer" name
	(no extension on either platform) - the one pair in this project's
	whole native-binary set that DIDN'T already have a Unix-distinguishing
	suffix, since GUI viewer isn't a Stata plugin. Both now get their own
	suffix too, for the same reason as every *NativePluginFilename()
	above (harmonisation 2026-09-02, docs/CERTIFICATION.md) - a real
	`net install` flattens all three platforms' binaries into ONE shared
	PLUS folder, so identical basenames collide.
*/
string scalar NweditViewerFilename(){
	string scalar os

	os = NwNativePlatform()
	if (os == "windows") return("nwedit_viewer_windows.exe")
	return("nwedit_viewer_" + os)
}

string scalar NweditViewerPath(){
	string scalar fname, found, dir

	fname = NweditViewerFilename()
	found = findfile(fname)
	if (found != "") return(found)

	dir = NativeGraphInstallDir()
	if (dir == "") return("")
	return(pathjoin(pathjoin(dir, "lib"),
		pathjoin("plugins", pathjoin(NweditViewerSubdir(), fname))))
}

real scalar NweditViewerAvailable(){
	string scalar p

	p = NweditViewerPath()
	if (p == "") return(0)
	return(fileexists(p))
}

/*
	Native betweenness centrality (Brandes 2001, unweighted/dichotomized -
	the same scope as calculate_betweenness() above; the weighted
	Dijkstra-based mode remains Mata-only, a documented follow-on).
	Marshals the tie list to native/nwgraph.c's own ALG_BETWEENNESS
	kernel via a single `plugin call' (one call per invocation, not per
	node/edge - the same boundary-crossing discipline nwergm's own native
	backend uses) and reads back one betweenness score per node.
	CALLER'S RESPONSIBILITY: check NativeGraphAvailable() first - this
	function does not itself fall back to Mata, matching
	calculate_betweenness_weighted()'s own "one function, one job"
	convention; nwbetween.ado's own dispatch decides which to call.
*/
real matrix `NWdef'::calculate_betweenness_native(){
	real matrix ties
	real scalar n, nties, nobs_needed, __junk
	string scalar origframe, argstr, cmd

	real colvector Cb

	n = get_nodes()
	// edgelist() stores an undirected tie SYMMETRICALLY (both (i,j) and
	// (j,i) rows already present - see its own header comment and
	// docs/SPARSE_BACKEND.md) - native/nwgraph.c's own adjacency
	// construction therefore never auto-adds a reverse edge itself (that
	// would double it for undirected networks); `isdirect' below is
	// passed through purely for the FINAL undirected-halving step,
	// matching calculate_betweenness()'s own identical halving. Ties
	// with weight <= 0 are excluded, matching calculate_betweenness()'s
	// own `edge_weight(m,n)>0' filter on signed networks.
	ties = edgelist()
	if (rows(ties) > 0) ties = select(ties, ties[.,3] :> 0)
	nties = rows(ties)

	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_native")
	stata("frame create __nwgraph_native")
	st_framecurrent("__nwgraph_native")

	nobs_needed = max((n, nties, 1))
	st_addobs(nobs_needed)
	// BUGFIX: st_addvar() returns the new variable's column index - a
	// bare (uncaptured) call makes Mata auto-display that return value
	// as an unrequested integer, exactly like any other uncaptured
	// top-level Mata expression. Masked here in ordinary use only
	// because nwbetween.ado's own call site is inside a `qui foreach'
	// block (confirmed directly: calling this method outside any qui
	// context prints "1 2 3" before doing anything else) - the
	// identical bug in unw_ergm.do's ErgmNativeSampleCore() was NOT
	// masked (no qui wraps nwergm.ado's own MCMLE call site), which is
	// what actually surfaced this for a user. Fixed here too, not just
	// where it happened to be visible.
	__junk = st_addvar("double", "v1")
	__junk = st_addvar("double", "v2")
	__junk = st_addvar("double", "v3")

	if (nties > 0) st_store((1::nties), ("v1","v2"), ties[.,(1,2)])

	// the fifth number is the number of threads: the processors Stata may use (c(processors): 1 in Stata/BE and /SE,
	// up to the licence in /MP); a plugin built before this argument existed ignores it
	argstr = strofreal(1) + " " + strofreal(n) + " " + strofreal(isdirect) + " " + strofreal(nties) + " " + strofreal(max((1, st_numscalar("c(processors)"))))

	// see ErgmNativeSampleCore()'s own identical comment (unw_ergm.do) on
	// why redefining an already-loaded plugin-type program is left in
	// place rather than dropped first.
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	cmd = "plugin call nwgraph_native v1 v2 v3, " + char(34) + argstr + char(34)
	stata(cmd)

	Cb = st_data((1::n), "v3")

	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_native")

	return(Cb)
}

/*
	Native (C) counterpart of fast_min_cut_search_edges(n, eu, ev, target)
	for nwkcomponents (native/nwgraph.c, ALG_KCONN_SEARCH): the vertex
	connectivity search of the graph with n nodes and the symmetric arc list
	(eu, ev), stopping as soon as a pair with fewer than `target' disjoint
	paths is found.  Returns (minflow, best_s, best_t); a connectivity of
	`target' or more comes back as `target' (see the C source).
	CALLER'S RESPONSIBILITY: NativeGraphAvailable().
*/
real rowvector nw_kconn_search_native(real scalar n, real colvector eu, real colvector ev, real scalar target){
	real scalar m, __junk
	string scalar origframe, argstr
	real rowvector res

	m = rows(eu)
	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_native")
	stata("frame create __nwgraph_native")
	st_framecurrent("__nwgraph_native")
	st_addobs(max((n, m, 3)))
	__junk = st_addvar("double", "v1")
	__junk = st_addvar("double", "v2")
	__junk = st_addvar("double", "v3")
	if (m > 0) st_store((1::m), ("v1","v2"), (eu, ev))
	argstr = "20 " + strofreal(n) + " 0 " + strofreal(m) + " " + strofreal(target)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	stata("plugin call nwgraph_native v1 v2 v3, " + char(34) + argstr + char(34))
	res = st_data((1::3), "v3")'
	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_native")
	return(res)
}

/*
	Native single-source-BFS-per-call all-pairs unweighted distance
	matrix - the compiled counterpart to bfs_hopdist_from()/
	calculate_distances_bfs() above. Unlike calculate_betweenness_native()
	(one plugin call handles all n sources internally, since betweenness
	aggregates across them into a single O(n) output), an all-pairs
	DISTANCE matrix is a genuine O(n^2) result, and the classic Stata
	Plugin Interface has no channel to hand one back directly - only the
	current dataset's own rows/columns via SF_vdata/SF_vstore. Rather
	than pre-expand a working frame to n^2 rows (real overhead of its
	own, and unbounded as n grows), this calls the plugin once PER
	SOURCE NODE, each call doing one compiled O(n+m) BFS traversal and
	returning one O(n) column - the exact same shape
	calculate_betweenness_native() already uses successfully, just
	looped n times here instead of internally once. The edge list and
	temporary frame are built once, outside the loop; only the `source'
	argument and the resulting column change per call.
	CALLER'S RESPONSIBILITY: check NativeGraphAvailable() first, same
	convention as calculate_betweenness_native().
*/
real matrix `NWdef'::calculate_distances_bfs_native(){
	real matrix ties, D
	real scalar n, nties, nobs_needed, __junk, i, nb, m, blocks
	string scalar origframe, argstr, cmd, vl
	string rowvector vn

	n = get_nodes()
	ties = edgelist()
	if (rows(ties) > 0) ties = select(ties, ties[.,3] :> 0)
	nties = rows(ties)
	// a plugin of kernel version 5 or later takes a block of consecutive sources per call (one call reads the ties
	// once for all of them); an older one answers one source per call, as before
	blocks = (nwg_comb_version() >= 5)
	nb = (blocks ? max((1, min((128, n)))) : 1)

	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_native")
	stata("frame create __nwgraph_native")
	st_framecurrent("__nwgraph_native")

	nobs_needed = max((n, nties, 1))
	st_addobs(nobs_needed)
	__junk = st_addvar("double", "v1")
	__junk = st_addvar("double", "v2")
	vn = "v" :+ strofreal(3..(2 + nb))
	__junk = st_addvar("double", vn)
	vl = invtokens(vn)

	if (nties > 0) st_store((1::nties), ("v1","v2"), ties[.,(1,2)])

	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")

	D = J(n, n, .)
	for (i = 1; i <= n; i = i + nb){
		m = min((nb, n - i + 1))
		argstr = strofreal(2) + " " + strofreal(n) + " " + strofreal(isdirect) + " " + strofreal(nties) + " " + strofreal(i) + (blocks ? " " + strofreal(m) + " " + strofreal(max((1, st_numscalar("c(processors)")))) : "")
		cmd = "plugin call nwgraph_native v1 v2 " + vl + ", " + char(34) + argstr + char(34)
		stata(cmd)
		D[|i, 1 \ i + m - 1, n|] = st_data((1::n), invtokens(vn[1..m]))'
	}

	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_native")

	return(D)
}


void `NWdef'::clean_matrix_2mode(){
	string colvector m, u
	real colvector idx
	real scalar g, i
	// General validation-stage finding (see docs/CERTIFICATION.md): this
	// method reads/writes `edge' directly with no dense guard, unlike
	// every other such method in this class. Its one live caller
	// (nw2fromedge.ado) happens to always call symmetrize() first (via
	// its own hardcoded `undirected' nwsym step), which itself already
	// calls ensure_dense_built() - so this was "accidentally safe" by
	// caller convention, not by design. Guarded explicitly here so it is
	// actually safe for any future caller, not just the current one.
	ensure_dense_built()
	// Blank every cell whose two nodes are in the same mode. This used to build the n x n STRING matrix
	// J(n,1,modes) :== J(1,n,modes') (about 10 GB at 15,000 nodes); the cells are now set mode by mode in
	// place (same result: edge :+ missing is missing).
	m = vec(modes)
	u = uniqrows(m)
	for (g = 1; g <= rows(u); g++){
		idx = selectindex(m :== u[g])
		for (i = 1; i <= rows(idx); i++){
			edge[idx[i], idx'] = J(1, rows(idx), .)
		}
	}
	sparse_built = `False'
}

// the extension struct is allocated by the first call that stores one of its members: while ext is NULL the network costs nothing in
// every interactive statement (a live struct instance counts per member exactly as a class instance does)
void `NWdef'::make_ext()
{
	struct nw_defx scalar e

	if (ext == NULL) ext = &e
}

void `NWdef'::set_description_mode1(string scalar description){
	make_ext()
	ext->description_mode1 = description
}

void `NWdef'::set_description_mode2(string scalar description){
	make_ext()
	ext->description_mode2 = description
}

string scalar `NWdef'::get_description_mode1(){
	if (ext == NULL) return("")
	return(ext->description_mode1)
}

string scalar `NWdef'::get_description_mode2(){
	if (ext == NULL) return("")
	return(ext->description_mode2)
}

void `NWdef'::set_provenance(string scalar note){
	make_ext()
	ext->provenance = note
}

string scalar `NWdef'::get_provenance(){
	if (ext == NULL) return("")
	return(ext->provenance)
}

void `NWdef'::set_temporal(real scalar d){
	make_ext()
	ext->istemporal = d
}

real scalar `NWdef'::is_temporal_boolean(){
	// BUGFIX: an uninitialized `real scalar' class field defaults to
	// Mata missing (.), not 0 - confirmed via a direct probe
	// (`class{real scalar flag}; t=cls(); if(t.flag) printf("truthy")'
	// prints "truthy" for a never-set field) - so a bare `if(istemporal)'
	// would report EVERY ordinary, never-declared-temporal network as
	// temporal, since `.' is truthy in Mata. Matches the existing,
	// already-correct is_2mode()'s own `is2mode == 1' convention -
	// mirrored here rather than inventing a second pattern.
	if (ext == NULL) return(0)
	return(ext->istemporal == 1)
}

string scalar `NWdef'::is_temporal(){
	if (ext == NULL) return("false")
	if (ext->istemporal == 1) return("true")
	return("false")
}

void `NWdef'::set_temporal_type(string scalar t){
	make_ext()
	ext->temporaltype = t
}

string scalar `NWdef'::get_temporal_type(){
	if (ext == NULL) return("")
	return(ext->temporaltype)
}

void `NWdef'::set_timevar(string scalar s){
	make_ext()
	ext->timevar = s
}

string scalar `NWdef'::get_timevar(){
	if (ext == NULL) return("")
	return(ext->timevar)
}

void `NWdef'::set_startvar(string scalar s){
	make_ext()
	ext->startvar = s
}

string scalar `NWdef'::get_startvar(){
	if (ext == NULL) return("")
	return(ext->startvar)
}

void `NWdef'::set_endvar(string scalar s){
	make_ext()
	ext->endvar = s
}

string scalar `NWdef'::get_endvar(){
	if (ext == NULL) return("")
	return(ext->endvar)
}

void `NWdef'::set_eventtimevar(string scalar s){
	make_ext()
	ext->eventtimevar = s
}

string scalar `NWdef'::get_eventtimevar(){
	if (ext == NULL) return("")
	return(ext->eventtimevar)
}

void `NWdef'::set_edge_time(real matrix m){
	make_ext()
	ext->edgetime = m
}

pointer(real matrix) `NWdef'::get_edge_time(){
	make_ext()
	return(&(ext->edgetime))
}

/*
	timesparse = 1: edgetime (or edgestart and edgeend) hold a list of (ego, alter, value) rows, one per observation, sorted by
	ego, alter, instead of an n x n matrix (large networks; see build_edge_value_triplets())
*/
real scalar `NWdef'::get_time_sparse(){
	if (ext == NULL) return(0)
	return(ext->timesparse == 1)
}

void `NWdef'::set_time_sparse(real scalar d){
	make_ext()
	ext->timesparse = d
}

void `NWdef'::set_edge_interval(real matrix s, real matrix e){
	make_ext()
	ext->edgestart = s
	make_ext()
	ext->edgeend = e
}

pointer(real matrix) `NWdef'::get_edge_start(){
	make_ext()
	return(&(ext->edgestart))
}

pointer(real matrix) `NWdef'::get_edge_end(){
	make_ext()
	return(&(ext->edgeend))
}

void `NWdef'::set_eventlist(real matrix m){
	make_ext()
	ext->eventlist = m
}

pointer(real matrix) `NWdef'::get_eventlist(){
	make_ext()
	return(&(ext->eventlist))
}

void `NWdef'::set_nodes_mode1(real scalar m1){
	make_ext()
	ext->nodesmode1 = m1
	make_ext()
	ext->nodesmode2 = get_nodes() - m1
}

void `NWdef'::set_nodes_mode2(real scalar m2){
	make_ext()
	ext->nodesmode2 = m2
}

void `NWdef'::set_modes(string rowvector m){
	modes = m
}

string matrix `NWdef'::get_modes(){
    if (cols(modes) == 0) {
		set_modes(J(1,get_nodes(),"1"))
	}
	return(modes)
}

/*
	Serializes the per-node mode assignment as "label=mode,label=mode,..."
	pairs - keyed by each node's own label rather than by bare position,
	so it survives round-tripping through nwsave/nwuse even though the
	reload path (nwfromedge, rebuilding the network from a saved
	edgelist) is not guaranteed to reproduce the exact original node
	ordering. Used by nwsave.ado (via a new _nwname.ado r(modes) return)
	to persist mode membership - previously NOT saved at all despite
	is2mode itself being saved correctly, a genuine, previously-
	undiscovered bug: nwsave's own edgelist-export step
	(nwtoedge ... ignore2mode) discards mode information by design (it
	is only meant to capture edges), and nothing else ever wrote the
	`modes' array out as data, so every saved-and-reloaded two-mode
	network silently lost its actual mode partition (only the boolean
	"is this a two-mode network" flag survived) - confirmed directly via
	a save/reload round-trip before this fix. See
	set_modes_from_labeled_string() below for the matching reload side.
*/
string scalar `NWdef'::get_modes_labeled_string(){
	string rowvector m
	string scalar result
	real scalar i

	m = get_modes()
	// one invtokens() call: the old pairwise string concatenation was O(n^2)
	// and cost ~1.5 s per nwname call at 40,000 nodes
	if (cols(nodes) == 0) return("")
	return(invtokens(nodes :+ "=" :+ m[|1,1 \ 1,cols(nodes)|], ","))
}

/*
	The undirected 0/1 matrix of a tie matrix, missing ties being no ties: in a directed or valued network a pair is tied
	when a value in either direction is positive. Missing values go first, each on its own, so that a missing value in one
	direction does not remove the tie of the other.
*/
pointer(real matrix) scalar nw_undirected01(real matrix M, real scalar arcs)
{
	real matrix A

	A = editmissing(M, 0)
	if (arcs) A = (A :> 0) :| (A' :> 0)
	else A = (A :!= 0)
	return(&(A))
}

/*
	What tokengetall() returns for a string split at one character, which is a parse character (pch, returned as a token)
	or a white-space character (wh, left out); no quotes. The time of tokengetall() grows with the square of the number
	of tokens (3 seconds for 40,000 node names), so the string is handed to it in chunks that end at a separator.
*/
string rowvector nw_splitchunks(string scalar s, string scalar wh, string scalar pch)
{
	string rowvector res, part
	string scalar sep
	transmorphic t
	real scalar len, a, b, c, k

	sep = wh + pch
	len = strlen(s)
	// at most one token between two separators, and the separators themselves
	res = J(1, 2 * (len - strlen(subinstr(s, sep, ""))) + 1, "")
	k = 0
	a = 1
	while (a <= len) {
		b = a + 4095
		while (b < len) {
			c = strpos(substr(s, b, 256), sep)
			if (c) {
				b = b + c - 1
				break
			}
			b = b + 256
		}
		if (b > len) b = len
		t = tokeninit(wh, pch, "", 0, 0)
		tokenset(t, substr(s, a, b - a + 1))
		part = tokengetall(t)
		if (cols(part)) {
			res[|k + 1 \ k + cols(part)|] = part
			k = k + cols(part)
		}
		a = b + 1
	}
	return(k ? res[|1 \ k|] : J(1, 0, ""))
}

/*
	The "label=mode" pairs of a list that was split at its commas: a label may hold commas itself, so pieces are
	joined again until one ends in =1 or =2.
*/
string rowvector nw_join_modepairs(string rowvector tok)
{
	string rowvector res
	string scalar cur, last
	real scalar i, started, k

	// the result is allocated once: a vector grown pair by pair takes time quadratic in the number of nodes
	res = J(1, cols(tok), "")
	k = 0
	cur = ""
	started = 0
	for (i = 1; i <= cols(tok); i++) {
		if (tok[i] == ",") {
			if (started) cur = cur + ","
			continue
		}
		cur = cur + tok[i]
		started = 1
		last = substr(cur, -2, 2)
		if (last == "=1" | last == "=2") {
			res[++k] = cur
			cur = ""
			started = 0
		}
	}
	return(k ? res[|1 \ k|] : J(1, 0, ""))
}

/*
	Reload side of get_modes_labeled_string() above - parses
	"label=mode,label=mode,..." pairs and places each mode value at
	whatever index that label currently occupies in `nodes' (via
	first_index_match(), not a positional assumption), so it is robust
	to the reloaded network's own node order potentially differing from
	the order in effect when the string was originally saved. A label
	from the string that is no longer found in the current `nodes'
	array (should not normally happen - node identity is exactly what
	the edgelist-based save/reload mechanism is meant to preserve - but
	handled defensively rather than assumed) is silently skipped rather
	than erroring. A blank string (e.g. reloading a legacy .nwdta file
	saved before this fix existed, which never wrote this data out at
	all) is a deliberate no-op: get_modes()'s own existing lazy default
	(all nodes "1") applies exactly as it always has, with no attempt
	to retroactively guess mode membership that was never actually
	saved - the same "do not silently reinterpret old data" principle
	nwuse.ado's own new2mode() handling already follows for is2mode.
*/
void `NWdef'::set_modes_from_labeled_string(string scalar s){
	string rowvector pairs
	string scalar lab, md, onepair
	real scalar idx, eqpos, i
	transmorphic scalar pos

	if (s == "") return
	get_modes()
	// Split at every comma (no whitespace splitting) and look labels up in a
	// hash of the node names: the former character-by-character scan with a
	// linear label search was O(n^2), minutes at 40,000 nodes.
	pairs = nw_join_modepairs(nw_splitchunks(s, "", ","))
	pos = asarray_create("string")
	for (i = cols(nodes); i >= 1; i--) asarray(pos, nodes[i], i)
	for (i = 1; i <= cols(pairs); i++) {
		onepair = pairs[i]
		if (onepair == ",") continue
		eqpos = strpos(onepair, "=")
		if (eqpos > 0) {
			lab = substr(onepair, 1, eqpos-1)
			md = substr(onepair, eqpos+1, .)
			if (asarray_contains(pos, lab)) {
				idx = asarray(pos, lab)
				modes[idx] = md
			}
		}
	}
}

real scalar `NWdef'::get_nodes_mode1(){
    return(sum(modes:=="1"))
}

real scalar `NWdef'::get_nodes_mode2(){
    return(sum(modes:=="2"))
}

string scalar `NWdef'::get_nodesvar_string(){
	return(invtokens(nodesvar," "))
}

string matrix `NWdef'::get_nodesvar(){
	return(nodesvar)
}

string scalar `NWdef'::get_nodenames_string(){
	return(invtokens(nodes,";"))
}

// Adds every label in a ";"-delimited string (get_nodenames_string()'s own
// format - see nwtoedge.ado's isolate-preservation char, issue #5) that
// is not already a node here, via add_node() - unlike add_node() itself,
// silently skips a label that already exists rather than erroring, since
// the whole point is "restore whatever isolates a round trip lost", not
// "assert this network never had these nodes before". Same manual
// semicolon/comma-scanning style as set_modes_from_labeled_string() above.
void `NWdef'::add_missing_nodes_from_string(string scalar s){
	string scalar remaining, lab
	real scalar semipos, idx

	if (s == "") return
	remaining = s
	while (strlen(remaining) > 0) {
		semipos = strpos(remaining, ";")
		if (semipos == 0) {
			lab = remaining
			remaining = ""
		}
		else {
			lab = substr(remaining, 1, semipos-1)
			remaining = substr(remaining, semipos+1, .)
		}
		idx = first_index_match(nodes, lab)
		if (idx == 0) add_node(lab)
	}
}

void `NWdef'::set_nodesvar(string matrix v){
	nodesvar = v
}

string matrix `NWdef'::get_edgelist_compressed(real scalar undirected){
	string matrix _edge
	_edge = get_edgelist(undirected)
	return(select(_edge, ((_edge[,3]:!= ".") :& (_edge[,3]:!= "0"))))
}

string matrix `NWdef'::get_edgelist(real scalar undirected){
	string matrix sender, receiver, sender_num, receiver_num
	real scalar i, size
	real matrix e, z
	
	receiver = J(get_nodes(), 1, nodes)	
	sender = J(1,get_nodes(), nodes')
	
	receiver_num = J(get_nodes(), 1, (1::get_nodes())')
	sender_num = J(1, get_nodes(), (1::get_nodes()))
	

	// -- TODO -- change to pointer matrix

	e = get_matrix_copy()
	if (undirected == 1) {
		z = lowertriangle(J(get_nodes(), get_nodes(), 1),1)  
	}
	else {
		z = J(get_nodes(), get_nodes(), 1)
	}
	return(select((vec(sender), vec(receiver), nw_realstr(nw_typedvalue(vec(e))), strofreal(vec(z)), nw_realstr(nw_typedvalue(vec(e'))),strofreal(vec(sender_num)), strofreal(vec(receiver_num))), vec(z)))
}


/*
	The ego, alter and value columns get_edgelist() lists (all N x N cells, or
	the lower triangle with `undirected'), written straight into three new
	variables of the data in memory (which must have no observations): ego and
	alter as the node names, value as the number get_edgelist() would show as
	text and destring would read back (nw_typedvalue()), in the same row
	order.  Replaces building a seven-column string matrix and parsing it again
	(four times slower).  Refused beyond 5e7 rows, where the list would take
	several GB and minutes; nwtoedge, compress lists only the ties.
*/
void `NWdef'::edgelist_full_to_vars(real scalar undirected, string scalar vego, string scalar valter, string scalar vnet, | real scalar crossmode){
	real scalar n, m, ml, k
	real colvector v, ri, ci, sel, p, d, g, vals
	string rowvector nm, md
	string colvector s

	n = get_nodes()
	m = (undirected ? n*(n+1)/2 : n*n)
	if (m > 5e7){
		error_handle("Listing every dyad of the " + strofreal(n) + " nodes of network `" + get_name() + "' would create " + strofreal(m) + " rows (more than 50,000,000). Use the option compress, which lists only the ties.", `errDenseTooLarge')
	}
	if (m == 0) {
		st_addvar("str1", vego); st_addvar("str1", valter); st_addvar("double", vnet)
		return
	}
	v = vec(get_matrix_copy())
	ri = mod((1::n*n) :- 1, n) :+ 1
	ci = floor(((1::n*n) :- 1) :/ n) :+ 1
	if (undirected){
		sel = nw_which(ri :>= ci)
		v = v[sel]; ri = ri[sel]; ci = ci[sel]
	}
	// two-mode: only the dyads between the modes (what nw2toedge keeps)
	if (crossmode == 1){
		md = get_modes()
		sel = nw_which((md')[ri] :!= (md')[ci])
		v = v[sel]; ri = ri[sel]; ci = ci[sel]
		m = rows(v)
		if (m == 0){
			st_addvar("str1", vego); st_addvar("str1", valter); st_addvar("double", vnet)
			return
		}
	}
	// values stored as float come out as typed (nw_typedvalue()), once per distinct value
	p = order(v, 1)
	d = J(m, 1, 0)
	d[1] = 1
	if (m > 1) d[|2 \ m|] = (v[p])[|2 \ m|] :!= (v[p])[|1 \ m-1|]
	g = runningsum(d)
	vals = nw_typedvalue((v[p])[nw_which(d)])
	// (a single distinct value is a scalar: it cannot be indexed by g)
	v[p] = (rows(vals) == 1 ? J(m, 1, vals) : vals[g])
	nm = nodes
	st_addobs(m)
	ml = max(strlen(nm))
	s = (nm')[ri]
	st_sstore(., st_addvar((ml > 2045 ? "strL" : "str" + strofreal(max((ml, 1)))), vego), s)
	s = (nm')[ci]
	st_sstore(., st_addvar((ml > 2045 ? "strL" : "str" + strofreal(max((ml, 1)))), valter), s)
	st_store(., st_addvar("double", vnet), v)
}

/*
	The distinct tie values of get_edgelist() (every cell, or the lower triangle
	with `undirected', missing diagonal included) with the number of cells
	holding each, written to two new variables (vval: the value as get_edgelist()
	shows it and destring reads it back, vfreq: the count) of the data in memory,
	which must have no observations.  O(ties): the zeros are counted, not
	listed.  What nwtabulate tabulates.
*/
void `NWdef'::value_counts_to_vars(real scalar undirected, string scalar vval, string scalar vfreq, | real scalar fwlimit){
	real scalar n, total, nz
	real colvector r, c, w, cw, keep, ri, ci, rt
	real matrix uc

	n = get_nodes()
	total = (undirected ? n*(n+1)/2 : n*n)
	// fwlimit (default 1): the counts are used as Stata frequency weights, which cannot exceed 2,147,483,647 in sum;
	// nwrecode only adds them up and passes 0
	if (args() < 4) fwlimit = 1
	if (fwlimit & total > 2147483647){
		error_handle("Tabulating the " + strofreal(n) + " nodes of network `" + get_name() + "' needs more than 2,147,483,647 dyad counts (Stata frequency weights). Use nwsummarize or nwdegree for networks of this size.", `errDenseTooLarge')
	}
	if (edgelist_sparse_ok()){
		ensure_sparse_built()
		r = csr_rows()
		c = colidx
		w = cweight
		if (undirected){
			keep = nw_which(r :>= c)
			w = w[keep]
		}
		if (isselfloop == 0) w = w \ J(n, 1, .)
		cw = J(rows(w), 1, 1)
		nz = total - rows(w)
		w = w \ 0
		cw = cw \ nz
	}
	else {
		w = vec(get_matrix_copy())
		if (undirected){
			ri = mod((1::n*n) :- 1, n) :+ 1
			ci = floor(((1::n*n) :- 1) :/ n) :+ 1
			w = w[nw_which(ri :>= ci)]
		}
		cw = J(rows(w), 1, 1)
	}
	uc = nw_group_counts(w, cw)
	// values stored as float come out as typed, then merge values that coincide afterwards
	rt = nw_typedvalue(uc[,1])
	uc = nw_group_counts(rt, uc[,2])
	uc = select(uc, uc[,2] :> 0)
	st_addobs(rows(uc))
	st_store(., st_addvar("double", vval), uc[,1])
	st_store(., st_addvar("double", vfreq), uc[,2])
}

/*
	Recode the tie values in place (nwrecode): oldv holds the distinct values
	the cells of this network show (as value_counts_to_vars() lists them,
	ascending, missing last) and newv what each becomes.  Every stored tie
	takes the new value of its (nw_typedvalue()) old one; ties that become
	0 are dropped.  Only valid when 0 stays 0, missing stays missing and no
	tie becomes missing (nw_recode_fastok()).  O(ties).  Returns 1 when the
	recoded matrix is symmetric, else 0.
*/
real scalar `NWdef'::recode_weights(real colvector oldv, real colvector newv){
	real matrix el
	real colvector rt, x, o, isold, pos, idx, neww, keep, r, c, k1, k2, o1, o2
	real scalar m, n, wasvalued

	ensure_sparse_built()
	n = get_nodes()
	// like the dense code (set_edge()), leave the valued flag as it was
	wasvalued = isvalued
	el = edgelist()
	m = rows(el)
	if (m == 0){
		set_edge_from_triplets(J(0,1,0), J(0,1,0), J(0,1,0), 1)
		isvalued = wasvalued
		return(1)
	}
	rt = nw_typedvalue(el[,3])
	// position of every tie value among the distinct old values
	x = oldv \ rt
	isold = J(rows(oldv), 1, 1) \ J(m, 1, 0)
	o = order((x, isold :== 0), (1, 2))
	pos = J(rows(x), 1, 0)
	pos[o] = runningsum(isold[o])
	idx = pos[|rows(oldv)+1 \ rows(x)|]
	neww = (rows(newv) == 1 ? J(rows(idx), 1, newv) : newv[idx])
	if (!any(neww :!= 0)){
		set_edge_from_triplets(J(0,1,0), J(0,1,0), J(0,1,0), 1)
		isvalued = wasvalued
		return(1)
	}
	keep = nw_which(neww :!= 0)
	r = el[keep, 1]
	c = el[keep, 2]
	neww = neww[keep]
	set_edge_from_triplets(r, c, neww, 1)
	isvalued = wasvalued
	k1 = r :* (n + 1) :+ c
	k2 = c :* (n + 1) :+ r
	o1 = order(k1, 1)
	o2 = order(k2, 1)
	return(all(k1[o1] :== k2[o2]) & all(neww[o1] :== neww[o2]))
}

/*
	nw_recode_matrix(M, oldv, newv): M with every cell replaced by the new
	value of its (nw_typedvalue()) old value; the cells of M hold only
	values listed in oldv.
*/
real matrix nw_recode_matrix(real matrix M, real colvector oldv, real colvector newv){
	real colvector x, o, isold, pos, idx

	x = oldv \ nw_typedvalue(vec(M))
	isold = J(rows(oldv), 1, 1) \ J(rows(x) - rows(oldv), 1, 0)
	o = order((x, isold :== 0), (1, 2))
	pos = J(rows(x), 1, 0)
	pos[o] = runningsum(isold[o])
	idx = pos[|rows(oldv)+1 \ rows(x)|]
	return(colshape((rows(newv) == 1 ? J(rows(idx), 1, newv) : newv[idx]), rows(M))')
}

/*
	nw_recode_fastok(oldv, newv): TRUE when a recode that maps the distinct
	values oldv to newv can be applied to the stored ties alone: 0 stays 0,
	missing stays missing, and no tie value becomes missing.
*/
real scalar nw_recode_fastok(real colvector oldv, real colvector newv){
	real colvector z, mm, nn

	z = oldv :== 0
	mm = oldv :>= .
	nn = (oldv :!= 0) :& (oldv :< .)
	if (any(z)) if (any(newv[nw_which(z)] :!= 0)) return(0)
	if (any(mm)) if (any(newv[nw_which(mm)] :!= oldv[nw_which(mm)])) return(0)
	if (any(nn)) if (any(newv[nw_which(nn)] :>= .)) return(0)
	return(1)
}

/*
	The rows of get_edgelist() whose cell is not exactly 0, computed from the
	stored ties (O(nnz) time and memory, no N x N matrix).  Same 7 columns as
	get_edgelist() (sender, receiver, value, in-selection flag "1", reverse
	cell value, sender index, receiver index), rows in no particular order.
	The blanked diagonal of a network without self-loops (value ".") is
	listed exactly as get_edgelist() lists it; with `undirected' only the
	lower triangle including the diagonal is listed.  Cells of value 0 are
	left out - callers that need them (the uncompressed edge list) use
	get_edgelist().
*/
string matrix `NWdef'::get_edgelist_sparse(real scalar undirected){
	real colvector r, c, w, keep, k1, k2, tag, K, ord, tg, wrev, hit, dg
	real scalar n, m
	string colvector rv

	ensure_sparse_built()
	n = get_nodes()
	r = csr_rows()
	c = colidx
	w = cweight
	// reverse cell value of every stored tie: look up (c,r) among the keys (r,c)
	m = rows(r)
	wrev = J(m, 1, 0)
	if (m > 0){
		k1 = r :* (n + 1) :+ c
		k2 = c :* (n + 1) :+ r
		K = k1 \ k2
		tag = J(m, 1, 1) \ J(m, 1, 2)
		ord = order((K, tag), (1, 2))
		tg = tag[ord]
		hit = selectindex(tg[2::2*m] :== 2 :& tg[1::2*m-1] :== 1 :& K[ord][2::2*m] :== K[ord][1::2*m-1])
		if (rows(hit) > 0){
			// position (in the stacked vector) of the probe row, and of its match just before it
			wrev[ord[hit :+ 1] :- m] = w[ord[hit]]
		}
	}
	if (undirected){
		keep = nw_which(r :>= c)
		r = r[keep,1]; c = c[keep,1]; w = w[keep,1]; wrev = wrev[keep,1]
	}
	if (isselfloop == 0){
		dg = (1::n)
		r = r \ dg
		c = c \ dg
		w = w \ J(n, 1, .)
		wrev = wrev \ J(n, 1, .)
	}
	m = rows(r)
	if (m == 0) return(J(0, 7, ""))
	rv = strofreal(r)
	// full precision (nw_realstr): strofreal() with the default format
	// keeps 7 digits (3 from 1e7 on) and would round large or fine values
	return((nodes[r]', nodes[c]', nw_realstr(w), J(m, 1, "1"), nw_realstr(wrev), rv, strofreal(c)))
}

/*
	TRUE when get_edgelist_sparse() lists exactly the non-zero cells of
	get_edgelist(): the network was never expanded to a dense matrix, or
	its dense matrix holds no missing cell besides the blanked diagonal
	(a missing cell - e.g. the same-mode dyads of a cleaned two-mode
	network - is not part of the sparse tie store).
*/
real scalar `NWdef'::edgelist_sparse_ok(){
	if (edge_dense_built == `False') return(1)
	return(missing(edge) == (isselfloop == 0 ? get_nodes() : 0))
}

/*
	Like edgelist_sparse_ok(), for a caller that only keeps the dyads between
	the modes of a two-mode network (nw2toedge): the missing cells of a
	cleaned two-mode network all lie between nodes of the same mode, so the
	stored ties list exactly the cross-mode non-zero cells.
*/
real scalar `NWdef'::edgelist_sparse_ok_cross(){
	real rowvector md
	real scalar i, bad

	if (edge_dense_built == `False') return(1)
	if (is2mode != 1) return(edgelist_sparse_ok())
	md = strtoreal(get_modes())
	// a missing cell between two nodes of different modes would be a tie the stored list cannot show; counted row by
	// row (the earlier one-line form built three n x n matrices)
	bad = 0
	for (i = 1; i <= cols(md); i++) {
		bad = bad + sum((edge[i, .] :== .) :& (md :!= md[i]))
		if (bad > 0) return(0)
	}
	return(1)
}

/*
	The ";"-delimited node list nwtoedge stores in the edge list dataset
	(characteristic _dta[nwtoedge_nodes]) so that nwfromedge can restore the
	isolates: all node names when that fits a Stata characteristic (67,784
	characters), otherwise only the names of the isolated nodes (appended
	after the tied nodes on reload), otherwise "".
*/
string scalar `NWdef'::get_isolate_source_string(){
	string scalar all
	real colvector dout, din
	real scalar n

	all = get_nodenames_string()
	if (strlen(all) <= 60000) return(all)
	ensure_sparse_built()
	n = get_nodes()
	dout = rowptr[|2 \ n+1|] - rowptr[|1 \ n|]
	if (isdirect){
		ensure_reverse_built()
		din = rowptr_in[|2 \ n+1|] - rowptr_in[|1 \ n|]
	}
	else din = dout
	all = invtokens(select(nodes, (dout :== 0 :& din :== 0)'), ";")
	if (strlen(all) <= 60000) return(all)
	return("")
}

void `NWdef'::drop_nodes(rowvector d){
	keep_nodes(d:==0)
}

void `NWdef'::keep_nodes(rowvector k){
	real matrix edge_new, el
	real colvector newid, keepc, ok
	real scalar wasvalued
	string matrix modes_new, nodesvar_new, nodes_new

	// sparse-native networks (edge_dense_built==`False') never populate
	// `edge' - without this, keep_nodes()/drop_nodes() silently operated
	// on an empty/stale dense matrix for such networks. Found while
	// building the induced-subgraph primitive for nwcohesion (harmonisation
	// unit 59) - every other dense-touching method already guards with
	// this same call (see e.g. check_symmetry() above).
	// A network held as stored ties keeps the ties between the remaining nodes, renumbered (no n x n matrix: nwdrop,
	// nwkeep, nwsubset of a large network)
	if (edge_dense_built == `False' & is2mode != 1 & cols(k) == cols(nodes)){
		wasvalued = isvalued
		el = edgelist()
		keepc = (k')
		newid = runningsum(keepc)
		nodes = select(nodes, k)
		nodesvar = select(nodesvar, k)
		modes = modes_new
		if (rows(el) > 0){
			ok = selectindex(keepc[el[., 1]] :& keepc[el[., 2]])
			if (rows(ok) > 0) el = (newid[el[ok, 1]], newid[el[ok, 2]], el[ok, 3])
			else el = J(0, 3, 0)
		}
		set_edge_from_triplets(el[., 1], el[., 2], el[., 3], isdirect)
		isvalued = wasvalued
		return
	}
	ensure_dense_built()

	if (cols(k) == cols(nodes)){
		nodes_new = select(nodes,k)
		nodesvar_new = select(nodesvar,k)
		if (is2mode == 1){
			modes_new = select(modes,k)
		}
		edge_new = select(edge,k)
		edge_new = select(edge_new,k')
		nodes = nodes_new
		nodesvar = nodesvar_new
		modes = modes_new
		edge = edge_new
		sparse_built = `False'
	}
}

/*
	Return a fresh, unregistered NWdef instance holding the induced
	subgraph on the nodes selected by `k' (a 0/1 rowvector, one entry per
	node of the CALLING network, same convention as keep_nodes()) -
	unlike keep_nodes()/drop_nodes(), which mutate the instance they are
	called on, this leaves the calling network completely untouched and
	hands back a standalone copy suitable for recursive algorithms (e.g.
	nwcohesion's Moody-White hierarchy, nwego's induced ego-network
	extraction) that need to keep re-deriving further subgraphs from the
	ORIGINAL network at each step. The returned instance is never added
	to the network store (`__nw.nws' names/pdefs) - it exists only as long
	as the caller holds the pointer, so purely-internal recursive use
	never pollutes the user-visible named-network namespace. set_selfloop()
	is called before set_edge() (the reverse of `NWsdef'::duplicate()'s
	order) because set_edge()'s own diagonal-handling reads
	is_selfloop_boolean() at the time it runs.
*/
pointer(class `NWdef' scalar) scalar `NWdef'::extract_subgraph(rowvector k){
	pointer(class `NWdef' scalar) scalar sub

	ensure_dense_built()
	sub = &(`NWdef'())
	sub->set_name(get_name() + "_sub")
	sub->set_selfloop(is_selfloop_boolean())
	sub->set_directed(is_directed_boolean())
	sub->set_valued(is_valued_boolean())
	sub->set_2mode(is_2mode_boolean())
	sub->set_edge(get_matrix_copy())
	sub->set_nodenames(get_nodenames())
	if (is_2mode_boolean() == 1){
		sub->set_modes(get_modes())
	}
	sub->set_nodesvar(get_nodesvar())
	sub->set_label(get_label())
	sub->set_caption(get_caption())
	sub->set_description_mode1(get_description_mode1())
	sub->set_description_mode2(get_description_mode2())

	sub->keep_nodes(k)

	return(sub)
}

/*
	copy_subgraph_into(): the SAME induced-subgraph construction as
	extract_subgraph() above, but writes into an ALREADY-REGISTERED
	`NWdef' instance (`dst') instead of allocating and returning a fresh,
	unregistered one - for a caller that needs the induced subgraph to
	become a genuine, user-visible named network in the `__nw.nws' store
	(e.g. nwneighbor's own `subnet()' option), matching nw2project.ado's
	own established "__nw.nws.add(name), _nwsyntax name, populate netobj
	directly" registration pattern rather than trying to splice a
	standalone extract_subgraph() pointer into that registry after the
	fact (unsupported/unverified). Deliberately NOT implemented by having
	extract_subgraph() call this (or vice versa) to share code - the two
	are already each other's full method body, kept as two independent,
	small, directly-readable copies rather than one delegating awkwardly
	through pointer indirection for a handful of set_X() calls.
*/
void `NWdef'::copy_subgraph_into(pointer(class `NWdef' scalar) scalar dst, rowvector k){
	ensure_dense_built()
	dst->set_selfloop(is_selfloop_boolean())
	dst->set_directed(is_directed_boolean())
	dst->set_valued(is_valued_boolean())
	dst->set_2mode(is_2mode_boolean())
	dst->set_edge(get_matrix_copy())
	dst->set_nodenames(get_nodenames())
	if (is_2mode_boolean() == 1){
		dst->set_modes(get_modes())
	}
	dst->set_nodesvar(get_nodesvar())
	dst->set_label(get_label())
	dst->set_caption(get_caption())
	dst->set_description_mode1(get_description_mode1())
	dst->set_description_mode2(get_description_mode2())

	dst->keep_nodes(k)
}

real scalar `NWdef'::is_selfloop_boolean(){
	return(isselfloop)
}

real scalar `NWdef'::is_valued_boolean(){
	return(isvalued)
}

real scalar `NWdef'::is_directed_boolean(){
	return(isdirect)
}

real scalar `NWdef'::is_2mode_boolean(){
	return(is2mode)
}
	
void `NWdef'::set_valued(real scalar d){
	isvalued = d
}

void `NWdef'::set_2mode(real scalar d){
	is2mode = d
}

/*
	TRUE unless `edge' is still the empty placeholder of a sparse-natively
	built network (see ensure_dense_built()).  Lets callers ask "is this
	matrix a view / is it filled" without forcing the N x N allocation.
*/
/*
	The value of one cell of the matrix.  For a network held as stored ties it comes from the sparse index (the
	dense matrix, which a read of one number would otherwise build, has a missing diagonal when the network has no
	self-loops and 0 for a pair without a tie).
*/
real scalar `NWdef'::cell_value(real scalar i, real scalar j){
	if (edge_dense_built == `False'){
		if (i == j & isselfloop != 1) return(.)
		return(edge_weight(i, j))
	}
	return((*get_matrix())[i, j])
}

real scalar `NWdef'::is_dense_built(){
	return(edge_dense_built != `False')
}

/*
	Row (ego) index of every stored CSR entry, aligned with colidx/cweight.
*/
real colvector `NWdef'::csr_rows(){
	real colvector r
	real scalar i, n

	ensure_sparse_built()
	n = get_nodes()
	r = J(rows(colidx), 1, 0)
	for (i = 1; i <= n; i++){
		if (rowptr[i+1] > rowptr[i]){
			r[|rowptr[i] \ rowptr[i+1]-1|] = J(rowptr[i+1]-rowptr[i], 1, i)
		}
	}
	return(r)
}

real scalar `NWdef'::check_symmetry(){
//!! TODO - change when network not saved as matrix edge
	real colvector r, c, w, k1, k2, o1, o2
	real scalar n

	// Sparse-native network that has never needed its dense matrix: compare
	// the off-diagonal (i,j,w) set with its transpose directly (the
	// diagonal is blanked/irrelevant exactly as in the dense comparison).
	if (edge_dense_built == `False' & !hasmissing(cweight)){
		ensure_sparse_built()
		n = get_nodes()
		r = csr_rows()
		c = colidx
		w = cweight
		if (rows(r) == 0) return(1)
		o1 = nw_which(r :!= c)
		if (rows(o1) == 0) return(1)
		r = r[o1,1]; c = c[o1,1]; w = w[o1,1]
		k1 = r :* (n + 1) :+ c
		k2 = c :* (n + 1) :+ r
		o2 = order(k2, 1)
		// the stored ties come in ascending (row, column) order, so k1 is already sorted (no sort, and the
		// permutation of a strictly ascending list is the identity); an unsorted list is sorted as before
		if (rows(k1) > 1) {
			if (!all(k1[|2 \ rows(k1)|] :> k1[|1 \ rows(k1)-1|])) {
				o1 = order(k1, 1)
				if (any(k1[o1] :!= k2[o2])) return(0)
				return(all(w[o1] :== w[o2]))
			}
		}
		if (any(k1 :!= k2[o2])) return(0)
		return(all(w :== w[o2]))
	}
	ensure_dense_built()
	if (edge == edge'){
		return(1)
	}
	return(0)
}

/*
pointer (real matrix) scalar `NWdef'::get_symmetrize(string scalar mode){
//!! TODO - change when network not saved as matrix edge	
	real matrix d, res1, res2
	d = diagonal(edge)
	
	if (mode == "sum") {
		return(&(edge  + edge'))
	}
	if (mode == "mean") {
		return(&((edge  + edge'):/2))
	}
	if (mode == "max") {
		res2 = (edge')
		res2 = ((edge') :> edge):* res2
		res1 = edge
		res1 = (edge :>= (edge')):* res1
		return(&res1 + res2
	}
	if (mode == "min") {
		res2 = (edge')
		res2 = ((edge') :< edge):* res2
		res1 = edge
		res1 = (edge :<= (edge')):* res1
		edge = res1 + res2
	}
	_diag(edge,d)
	set_directed(0)
}*/

/*
	Symmetrization straight on the sparse triplets, for a network whose
	dense matrix was never built.  Cell (i,j) becomes f(a_ij, a_ji) with
	the same f and the same "no tie = 0" convention as the dense code in
	symmetrize(); diagonal entries (only present when self-loops are
	allowed) are kept unchanged.  Like the dense code it leaves isvalued
	as it was.
*/
void `NWdef'::symmetrize_sparse(string scalar mode){
	real colvector r, c, w, off, dg, ego, alt, ke, a, b, v, ord, sk
	real matrix info
	real scalar n, nn, wasvalued

	ensure_sparse_built()
	wasvalued = isvalued
	n = get_nodes()
	r = csr_rows()
	c = colidx
	w = cweight

	dg = nw_which(r :== c)
	off = nw_which(r :!= c)
	ego = r[off,1] \ c[off,1]
	alt = c[off,1] \ r[off,1]
	nn = rows(off)
	ke = ego :* (n + 1) :+ alt
	a = w[off,1] \ J(nn, 1, 0)
	b = J(nn, 1, 0) \ w[off,1]

	if (rows(ke) > 0){
		ord = order(ke, 1)
		ke = ke[ord]; ego = ego[ord]; alt = alt[ord]; a = a[ord]; b = b[ord]
		info = panelsetup(ke, 1)
		a = panelsum(a, info)
		b = panelsum(b, info)
		ego = ego[info[,1]]
		alt = alt[info[,1]]
		if (mode == "sum") v = a :+ b
		else if (mode == "mean") v = (a :+ b) :/ 2
		else if (mode == "max") v = (a :>= b) :* a :+ (b :> a) :* b
		else v = (a :<= b) :* a :+ (b :< a) :* b
	}
	else {
		v = J(0, 1, 0)
	}

	ego = ego \ r[dg,1]
	alt = alt \ c[dg,1]
	v = v \ w[dg,1]
	set_edge_from_triplets(ego, alt, v, 0)
	isvalued = wasvalued
	set_directed(0)
}

void `NWdef'::symmetrize(string scalar mode){
//!! TODO - change when network not saved as matrix edge
	real matrix d, res1, res2
	real scalar i, nn
	real rowvector rw, cl, v1, v2

	if (edge_dense_built == `False' & !hasmissing(cweight)){
		symmetrize_sparse(mode)
		return
	}
	ensure_dense_built()
	d = diagonal(edge)
	// a tie observed in one direction is not lost because the other direction is missing (min: unknown, stays missing)
	if (mode != "min") nw_sym_gapfill(edge, mode != "sum")

	// large matrix: pair by pair (row i against column i, above the diagonal) in place; the formulas are the ones
	// below, cell by cell, but no n x n temporaries (the matrix expressions below hold up to five)
	if (rows(edge) > 2000 & (mode == "sum" | mode == "mean" | mode == "max" | mode == "min")) {
		nn = rows(edge)
		for (i = 1; i < nn; i++) {
			rw = edge[i, (i+1)..nn]
			cl = edge[(i+1)..nn, i]'
			if (mode == "sum") {
				v1 = rw + cl
				v2 = cl + rw
			}
			else if (mode == "mean") {
				v1 = (rw + cl) :/ 2
				v2 = (cl + rw) :/ 2
			}
			else if (mode == "max") {
				v1 = ((rw :>= cl) :* rw) + ((cl :> rw) :* cl)
				v2 = ((cl :>= rw) :* cl) + ((rw :> cl) :* rw)
			}
			else {
				v1 = ((rw :<= cl) :* rw) + ((cl :< rw) :* cl)
				v2 = ((cl :<= rw) :* cl) + ((rw :< cl) :* rw)
			}
			edge[i, (i+1)..nn] = v1
			edge[(i+1)..nn, i] = v2'
		}
		_diag(edge, d)
		set_directed(0)
		sparse_built = `False'
		return
	}
	
	if (mode == "sum") {
		edge = edge  + edge'
	}
	if (mode == "mean") {
		edge = (edge  + edge'):/2
	}
	if (mode == "max") {
		res2 = (edge')
		res2 = ((edge') :> edge):* res2
		res1 = edge
		res1 = (edge :>= (edge')):* res1
		edge = res1 + res2
	}
	if (mode == "min") {
		res2 = (edge')
		res2 = ((edge') :< edge):* res2
		res1 = edge
		res1 = (edge :<= (edge')):* res1
		edge = res1 + res2
	}
	_diag(edge,d)
	set_directed(0)
	sparse_built = `False'
}

/*
	Generalized (Opsahl et al. 2010) degree centrality: k_i * (s_i/k_i)^alpha,
	where k_i is unweighted degree (tie count) and s_i is weighted degree
	(tie-value sum). Both use the sparse index instead of a full-matrix
	rowsum/colsum. get_indegree() falls back to the forward (out) index for
	undirected networks, matching how neighbors_in() does the same - `edge'
	already stores undirected ties symmetrically, so out-ties are the
	complete tie set and no reverse index is built for them in the first
	place (build_sparse_index() only builds rowptr_in/colidx_in/edgeid_in
	when isdirect).
*/
real matrix `NWdef'::get_indegree(real scalar alpha){
	real matrix s, k
	real colvector idx
	real scalar i, n

	ensure_sparse_built()
	n = get_nodes()
	s = J(n,1,0)
	k = J(n,1,0)
	if (!isdirect){
		if (n > 0 & !hasmissing(cweight)){
			// the tie count and the sum of the tie values of every node by panel sums over the index: the same
			// values added in the same order as in the loop below, so identical to the last bit (panelsum() does
			// not skip missing values as sum() does, hence the test)
			k = rowptr[|2 \ n+1|] - rowptr[|1 \ n|]
			idx = colshape(selectindex(k :> 0), 1)
			if (rows(idx) > 0) s[idx, 1] = panelsum(cweight, (rowptr[idx, 1], rowptr[idx :+ 1, 1] :- 1))
		}
		else {
			for (i=1; i<=n; i++){
				if (rowptr[i+1] > rowptr[i]){
					k[i,1] = rowptr[i+1] - rowptr[i]
					s[i,1] = sum(cweight[|rowptr[i],1 \ rowptr[i+1]-1,1|])
				}
			}
		}
	}
	else {
		ensure_reverse_built()
		if (n > 0 & !hasmissing(cweight) & rows(rowptr_in) == n + 1){
			k = rowptr_in[|2 \ n+1|] - rowptr_in[|1 \ n|]
			idx = colshape(selectindex(k :> 0), 1)
			if (rows(idx) > 0) s[idx, 1] = panelsum(cweight[edgeid_in, 1], (rowptr_in[idx, 1], rowptr_in[idx :+ 1, 1] :- 1))
		}
		else if (rows(rowptr_in) == n + 1){
			// (a directed network without any arc has no index: every indegree is 0)
			for (i=1; i<=n; i++){
				if (rowptr_in[i+1] > rowptr_in[i]){
					k[i,1] = rowptr_in[i+1] - rowptr_in[i]
					s[i,1] = sum(cweight[edgeid_in[|rowptr_in[i],1 \ rowptr_in[i+1]-1,1|],1])
				}
			}
		}
	}
	return(editmissing((k :* ((s :/ k) :^ alpha)),0))
}

real matrix `NWdef'::get_outdegree(real scalar alpha){
	real matrix s, k
	real colvector idx
	real scalar i, n

	ensure_sparse_built()
	n = get_nodes()
	s = J(n,1,0)
	k = J(n,1,0)
	if (n > 0 & !hasmissing(cweight)){
		// panel sums over the index, identical to the loop below to the last bit (see get_indegree())
		k = rowptr[|2 \ n+1|] - rowptr[|1 \ n|]
		idx = colshape(selectindex(k :> 0), 1)
		if (rows(idx) > 0) s[idx, 1] = panelsum(cweight, (rowptr[idx, 1], rowptr[idx :+ 1, 1] :- 1))
	}
	else {
		for (i=1; i<=n; i++){
			if (rowptr[i+1] > rowptr[i]){
				k[i,1] = rowptr[i+1] - rowptr[i]
				s[i,1] = sum(cweight[|rowptr[i],1 \ rowptr[i+1]-1,1|])
			}
		}
	}
	return(editmissing((k :* ((s :/ k) :^ alpha)),0))
}

string matrix `NWdef'::get_nodenames(){
	return(nodes)
}

/*
	Sync network with dataset
*/
void `NWdef'::data_sync(){
	real scalar newobs
	real scalar N, z, v
	string colvector newnodename

	z = 0
	if (_st_varindex("`nw_nodename'") == .) {
		v= st_addvar("str40","`nw_nodename'")
		z = st_nobs()
	}
	
	update_match()
	newobs = sum(ext->match[,2]:==.) - z
	
	N = st_nobs()
	if (newobs > 0){
		st_addobs(newobs)
		newnodename = select(nodes,(ext->match[.,2]:==.)')'
		st_sstore(((N+1)::(N+newobs)),"`nw_nodename'", newnodename)	
		update_match()
	}
}

/*
	Update matching between nodes 1,2,3... and cases in the dataset.
*/
void `NWdef'::update_match(){
	make_ext()
	ext->match = match_xy(nodes',st_sdata(.,"`nw_nodename'"))	
}

/*
	Update variable names that should be used when loading data to Stata
*/
void `NWdef'::update_nodesvar(){
	transmorphic A
	string colvector sv
	real scalar k, i, dup

	k = cols(nodes)
	nodesvar = strtoname(nodes)
	// two nodes with the same variable name: every node gets the default name (n1, n2, ...).  The duplicate test
	// compared all pairs in the first version (quadratic: 9 s at 10,000 nodes, on every rename or creation); a hash
	// finds the same (not a sort: a Mata sort advances the state that breaks ties in the sorts that follow, and with
	// it the order of the data rows that belong to no node).  The hash costs half a second at 100,000 nodes, so a
	// large network (more than 5,000 nodes) is checked with one sort of the names instead and a comparison of
	// neighbours: the same duplicates, a few hundredths of a second.  Small networks keep the hash.
	if (k > 5000) {
		sv = sort(nodesvar', 1)
		dup = any(sv[|2 \ k|] :== sv[|1 \ k-1|])
		if (dup) nodesvar = J(1,k,"`nwvars_def_pref'") + (strofreal(1::k))'
	}
	else if (k > 1) {
		A = asarray_create("string", 1)
		dup = 0
		for (i = 1; i <= k; i++) {
			if (asarray_contains(A, nodesvar[i])) {
				dup = 1
				break
			}
			asarray(A, nodesvar[i], 1)
		}
		if (dup) nodesvar = J(1,k,"`nwvars_def_pref'") + (strofreal(1::k))'
	}
}

/*
	Get number of self-loops
*/
real scalar `NWdef'::get_selfloops_number(){
	real matrix  d
	
	if (isselfloop == 1) { 
		if (edge_dense_built == `False'){
			ensure_sparse_built()
			return(sum((csr_rows() :== colidx) :& (cweight :!= 0) :& (cweight :!= .)))
		}
		d = diagonal(*get_matrix())
		return(sum(d :/ d))	
	}
	else {
		return(0)
	}
}

/*
	Get network density
*/
real scalar `NWdef'::get_density(){
	pointer(real matrix) scalar e
	real scalar num, den

	// stored ties: the sum of the 0/1 matrix is the number of ties (valued) or the sum of their values (unvalued),
	// the number of cells that are not missing is n^2 less the blanked diagonal and the ties of missing value
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		den = get_nodes()^2 - (isselfloop == 0 ? get_nodes() : 0) - sum(cweight :== .)
		num = (is_valued() == "false" ? sum(cweight) : sum(cweight :!= . :& cweight :!= 0))
		return(num / den)
	}

	e = get_matrix_unvalued()
	return(sum(*e)/ sum(*e:!= .))
}


/*
	Get edges counts
*/
real scalar `NWdef'::get_edges_count(){
	pointer(real matrix) scalar e
	
	// a network held as stored ties: counted on them (the dense route builds the n x n matrix and three more)
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		return(sum(cweight :!= . :& cweight :!= 0)/2)
	}
	e = get_matrix()
	return(sum(*e:!=. :& *e:!=0)/2)
}

/*
	Get sum of edge values
*/
real scalar `NWdef'::get_edges_sum(){
	pointer(real matrix) scalar e
	
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		return(sum(cweight)/2)
	}
	e = get_matrix()
	return(sum(*e)/2)
}

/*
	Get arcs counts
*/
real scalar `NWdef'::get_arcs_count(){
	pointer(real matrix) scalar e

	if (edge_dense_built == `False'){
		ensure_sparse_built()
		return(sum(cweight :!= . :& cweight :!= 0))
	}
	e = get_matrix()
	return(sum(*e:!=. :& *e:!=0))
}

/*
	Get sum of arc values
*/
real scalar `NWdef'::get_arcs_sum(){
	pointer(real matrix) scalar e
	
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		return(sum(cweight))
	}
	e = get_matrix()
	return(sum(*e))
}

/*
	Get missing edge values
*/
real scalar `NWdef'::get_missing_edges(){
	pointer(real matrix) scalar e

	// Sparse-native, dense matrix not built: the dense count includes the
	// blanked (missing) diagonal when self-loops are off, so add it here.
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		return(sum(cweight :== .) + (isselfloop == 0 ? get_nodes() : 0))
	}
	
	e = get_matrix()
	return(missing(*e))
}

/*
	Get minimum edge value
*/
real scalar `NWdef'::get_minimum(){
	pointer(real matrix) scalar e
	real scalar mn
	
	// stored ties: the smallest tie value, and 0 when some cell that is not missing holds no tie
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		mn = (rows(cweight) > 0 ? min(cweight) : .)
		if (get_nodes()^2 - (isselfloop == 0 ? get_nodes() : 0) - rows(cweight) > 0) mn = min((mn, 0))
		return(mn)
	}
	e = get_matrix()
	return(min(*e))
}

/*
	Get maximum edge value
*/
real scalar `NWdef'::get_maximum(){
	pointer(real matrix) scalar e
	real scalar mx
	
	if (edge_dense_built == `False'){
		ensure_sparse_built()
		mx = (rows(cweight) > 0 ? max(cweight) : .)
		if (get_nodes()^2 - (isselfloop == 0 ? get_nodes() : 0) - rows(cweight) > 0) mx = max((mx, 0))
		return(mx)
	}
	e = get_matrix()
	return(max(*e))
}

/*
	Set network label
*/
void `NWdef'::set_label(string scalar s){
	make_ext()
	ext->label = s
}

/*
	Set network caption
*/
void `NWdef'::set_caption(string scalar s){
	make_ext()
	ext->caption = s
}

/*
	Set new nodes
*/
void `NWdef'::set_nodes(rowvector n){
	nodes = n
}

void `NWdef'::set_nodenames(rowvector n){
	nodes = n
}

`BOOL' `NWdef'::rename_nodename(string scalar oldname, string scalar newname){
	real scalar i
	if (cols(selectindex(nodes:== newname)) != 0) {
		return(0)
	}
	else {
		i = selectindex(nodes:== oldname)
		if (cols(i) == 0) {
			return(0)
		}
		else {
			nodes[i[1]] = newname
			update_nodesvar()
			return(1)
		}
	}
}


void `NWdef'::set_nodes_from_string(string scalar s){
	nodes = tokens(s,";")
}

/*
	Return network label
*/
string scalar `NWdef'::get_label(){
	if (ext == NULL) return("")
	return(ext->label)
}

/*
	Return network caption
*/
string scalar `NWdef'::get_caption(){
	if (ext == NULL) return("")
	return(ext->caption)
}

/*
	Return true/false string if network is valued
*/
string scalar `NWdef'::is_valued(){
	if (isvalued == 1) {
		return("true")
	}
	else {
		return("false")
	}
}

/*
	Return true/false string if network has self-loops
*/
string scalar `NWdef'::is_selfloop(){
	if (isselfloop == 1) {
		return("true")
	}
	else {
		return("false")
	}
}

/*
	Return true/false string if network is two-mode
*/
string scalar `NWdef'::is_2mode(){
	if (is2mode == 1) {
		return("true")
	}
	else {
		return("false")
	}
}

/*
	Return true/false string if network is directed
*/
string scalar `NWdef'::is_directed(){
	if (isdirect == 1) {
		return("true")
	}
	else {
		return("false")
	}
}

/* 
	Return list of variables for network representation in dataset
*/
string scalar `NWdef'::get_vars(){
	 string scalar s
	 real scalar i
	 
	 for(i = 1 ; i<= get_nodes(); i++) {
			s = s + " " + ustrtoname(nodes[i])
	 }
	 return(s)
}
	
/*
	Return number of nodes
*/
real scalar `NWdef'::get_nodes(){
	return(cols(nodes))
}

/*
	Return name of a network
*/
string scalar `NWdef'::get_name(){
	return(name)
}

/*
	Create a network with n nodes
*/
void `NWdef'::create(real scalar n, | string scalar prefix) {
	real scalar v
	zap()
	if(args() == 1) {
		nodes = "`nwvars_def_pref'" :+ strofreal((1..n))
	}
	else {
		nodes = prefix :+ strofreal((1..n))	
	}
	update_nodesvar()
	init_edge()
	
	if (_st_varindex("`nw_nodename'") == .) {
		v = st_addvar("str40","`nw_nodename'")
	}
}

/*
	Set a network
*/
void `NWdef'::set(string scalar networkname, string colvector nodenames, real matrix edge, `BOOL' isdirect){
	this.name = networkname
	this.nodes = nodenames
	this.edge = edge
	this.isdirect = isdirect
	
	this.isvalued = any((edge :< .) :& (edge :!= 0) :& (edge :!= 1))
} 

/*
	Create a network with n nodes by name
*/
void `NWdef'::create_by_name(string rowvector name) {
	real scalar v

	zap()
	nodes = name
	update_nodesvar()
	init_edge()
	if (_st_varindex("`nw_nodename'") == .) {
		v =	st_addvar("str40","`nw_nodename'")
	}

}

/*
	Genuinely sparse-native counterpart to create_by_name(): identical
	except it calls init_edge_sparse() instead of init_edge(), so node
	identity/count can be established WITHOUT allocating an N x N `edge'
	matrix - create_by_name() itself does (via init_edge()'s
	J(size,size,0)), which would defeat set_edge_from_triplets()'s purpose
	for any caller that needs both. Added as a separate method rather than
	changing create_by_name() itself: every existing command relies on
	create_by_name() leaving `edge' immediately dense-valid, and changing
	that default for everyone is a much larger, riskier change than this
	narrowly-scoped addition needs.
*/
void `NWdef'::create_by_name_sparse(string rowvector name) {
	real scalar v

	zap()
	nodes = name
	update_nodesvar()
	init_edge_sparse()
	if (_st_varindex("`nw_nodename'") == .) {
		v =	st_addvar("str40","`nw_nodename'")
	}
}

/* 
	Set name property
*/
void `NWdef'::set_name(string scalar s) {
	name = s 
}

/* 
	REMOVE SELFLOOPS!!!! This sucks
	
	Set isselfloop property
*/
void `NWdef'::set_selfloop(real scalar d) {
	isselfloop = d
	if (isselfloop == 0) {
		_diag(edge,.)
	}
}


/* 
	Set isdirect property
*/
void `NWdef'::set_directed(real scalar d) {
	isdirect = d
}

/*
	Initialize edge matrix
*/
void `NWdef'::init_edge() {
	real scalar size
//!! create edge matrix based on edgetype
	size = cols(nodes)
	edge = J(size, size, 0)
	sparse_built = `False'
	edge_dense_built = `True'
}

/*
	Sparse-native counterpart to init_edge(): establishes an empty (no
	edges yet) sparse index for `size' nodes WITHOUT allocating the N x N
	`edge' matrix. Pairs with create_by_name_sparse() / a later
	set_edge_from_triplets() call.
*/
void `NWdef'::init_edge_sparse() {
	real scalar size

	size = cols(nodes)
	edge = J(0, 0, 0)
	edge_dense_built = `False'
	rowptr = J(size+1, 1, 1)
	colidx = J(0, 1, 0)
	cweight = J(0, 1, 0)
	rowptr_in = J(0, 1, 0)
	colidx_in = J(0, 1, 0)
	edgeid_in = J(0, 1, 0)
	rev_pending = 0
	sparse_built = `True'
}

/*
	set_edge() that takes the matrix over instead of copying it (swap): the argument is left holding the old,
	empty matrix.  For callers that build a matrix only to hand it to the network (nwset); with an n x n matrix
	of 20,000 nodes it saves 3.2 GB.
*/
void `NWdef'::set_edge_take(real matrix edge1) {
	swap(edge, edge1)
	if (is_selfloop_boolean() == 0){
		_diag(edge, .)
	}
	sparse_built = `False'
	edge_dense_built = `True'
}

/*
	Set edge matrix
*/
void `NWdef'::set_edge(real matrix edge1) {
	if (is_selfloop_boolean() == 0){
		edge = edge1
		_diag(edge, .)
	}
	else {
		edge = edge1
	}
	sparse_built = `False'
	edge_dense_built = `True'
}

/*
	Get a copy of the edge matrix
*/
real matrix `NWdef'::get_matrix_copy() {
//!! generate edge matrix based on edgetype
	real matrix e
	ensure_dense_built()
	e = edge

	if (isselfloop == 0){
		_diag(e,.)
		return(e)
	}
	else {
		return(edge)
	}
	return(edge)
}

/*
	Get a copy of the unvalued edge matrix
	and replace missings with zeros
*/
real matrix `NWdef'::get_matrix_unvalued_copy() {
//!! generate edge matrix based on edgetype
	real matrix e
	ensure_dense_built()
	e = (edge:!= 0 :& edge :!= .)
	return(e)
}


/*
	Get pointer to edge matrix
*/
pointer(real matrix) `NWdef'::get_matrix(){
	ensure_dense_built()
	return(&edge)
}

/*
	Get pointer to unvalued edge matrix
	and replace missings with zeros
*/
pointer(real matrix) `NWdef'::get_matrix_unvalued(){
	ensure_dense_built()
	if (is_valued()== "false"){
		return (&edge)
	}
	else {
		return(&((edge:!=0 :& edge:!=.) :+ ((edge:==.) :* edge)))
	}
}

/*
	Get pointer to modified edge matrix.

	For example:
		get_matrix(0,0) - returns unvalued and undirected matrix
		get_matrix(1,0) - returns valued and undirected matrix
		get_matrix(0,1) - returns unvalued and directed matrix
		get_matrix(1,1) - returns valued and directed matrix
	
	Note: Symmetrization uses option "max"
	
*/
pointer(real matrix) `NWdef'::get_matrix_mod(real scalar getvalued, real scalar getdirected){
	real matrix res1, res2, d, E

	ensure_dense_built()
	if (isvalued == getvalued & isdirect == getdirected){
		return (&edge)
	}
	else {
		if (getvalued == 0 & getdirected == 1){ 
			if (isvalued == 0) {
				return (&(edge))
			}
			else {
				return(&((edge:>0 :& edge:!=.) :+ ((edge:==.) :* edge)))
			}
		}
		if (getvalued == 1 & getdirected == 1){ 
			return(&(edge))
		}
		if (getvalued == 1 & getdirected == 0){ 
			if (isdirect == 0) {
				return (&(edge))
			}
			else {
				E = edge
				nw_sym_gapfill(E, 1)
				res2 = (E')
				res2 = ((E') :> E):* res2
				res1 = E
				res1 = (E :>= (E')):* res1
				return(&((res1 + res2) :+ ((E:==.) :* E)))
			}
		}
		if (getvalued == 0 & getdirected == 0 ) {
			if (isdirect == 0 & isvalued == 0) {
				return (&(edge))
			}
			else {
				E = edge
				nw_sym_gapfill(E, 1)
				res2 = (E')
				res2 = ((E') :> E):* res2
				res1 = E
				res1 = (E :>= (E')):* res1
				return(&(((res1 + res2):>0 :& (res1 + res2):!=.) :+ ((E:==.) :* E)))
			}
		}
	}
}




/* the number of ordered pairs (i, j) of a network with (j, i) an observed tie and (i, j) missing */
real scalar nw_sym_ngaps(pointer(class nw_def scalar) scalar p)
{
	pointer(real matrix) scalar M
	real scalar i, n, k
	real rowvector rw, cl

	// (the count of missing cells includes the blanked diagonal of a network without self-loops)
	if (p->get_missing_edges() == 0) return(0)
	if (p->get_missing_edges() <= p->get_nodes() & p->is_selfloop() != "true") return(0)
	M = p->get_matrix()
	n = rows(*M)
	k = 0
	for (i = 1; i < n; i++) {
		rw = (*M)[i, (i+1)..n]
		cl = (*M)[(i+1)..n, i]'
		k = k + sum((rw :>= .) :& (cl :< .) :& (cl :!= 0)) + sum((cl :>= .) :& (rw :< .) :& (rw :!= 0))
	}
	return(k)
}

real matrix `NWdef'::calculate_dyadcensus(){
    real scalar asym
    real scalar mutual
    real scalar null
    real matrix el
    real colvector k1, k2, kk
    real scalar nn, m, m2
    real matrix U

    // stored ties (every tie of an unvalued network is a 1): the dyads are found by matching each tie with its reverse
    if (edge_dense_built == `False' & isselfloop != 1 & (is_valued() == "true" | all(cweight :== 1))) {
        el = edgelist()
        el = select(el, (el[., 1] :!= el[., 2]) :& (el[., 3] :!= 0) :& (el[., 3] :!= .))
        nn = get_nodes()
        m = rows(el)
        k1 = el[., 1] :* (nn + 1) :+ el[., 2]
        k2 = el[., 2] :* (nn + 1) :+ el[., 1]
        kk = k1 \ k2
        // an arc whose reverse is a tie too appears twice in kk (once as itself, once as the reverse of the other)
        m2 = (m > 0 ? 2 * m - rows(uniqrows(kk)) : 0)
        mutual = m2 / 2
        asym = m - m2
        null = nn * (nn - 1) / 2 - asym - mutual
        if (is_2mode_boolean() == 1) null = get_nodes_mode1() * get_nodes_mode2() - asym - mutual
        return((mutual, asym, null))
    }

    // missing ties count as no tie, each direction on its own (before: a missing direction also removed the observed one)
    U = editmissing(get_matrix_unvalued_copy(), 0)
    asym = sum((U - U'):==1) + sum((U - U'):==-1)
    asym = asym / 2
    mutual = sum(U :* U') / 2
    null = rows(U)
    // was "(null * (null - 1)) - asym - mutual" - n*(n-1) is the count
    // of ORDERED pairs, but a dyad is an UNORDERED pair (i,j)==(j,i)),
    // so the total dyad count is n*(n-1)/2, not n*(n-1) - the missing
    // /2 silently doubled every reported null-dyad count (confirmed via
    // 3 hand-computable networks: a fully-connected undirected triangle
    // reported null=3 instead of the correct 0; a 3-node directed
    // network with one mutual/one asym/one null dyad reported null=4
    // instead of 1; an empty 3-node network reported null=6 instead of
    // 3 - in every case exactly double the correct value, landing
    // entirely in null since mutual/asym are computed independently and
    // were already correct). reciprocity (mutual/(mutual+asym)) does not
    // depend on null, so this bug was invisible in that stored result -
    // only r(_001)/the displayed "Null" column were wrong.
    null = (null * (null - 1) / 2) - asym - mutual

    if (is_2mode_boolean() == 1) {
        null = get_nodes_mode1() * get_nodes_mode2() - asym - mutual
    }
    return((mutual, asym, null))
}

/*
	dyadstate(a,b): the 4-way state of the dyad between a and b -
	0=null, 1=a->b only, 2=b->a only, 3=mutual. Used by
	calculate_triadcensus() below (real self-loops never occur, so a
	and b are always distinct in every caller).
*/
real scalar `NWdef'::dyadstate(real scalar a, real scalar b){
	real scalar fab, fba
	fab = has_edge(a,b)
	fba = has_edge(b,a)
	if (fab & fba) return(3)
	if (fab) return(1)
	if (fba) return(2)
	return(0)
}

/*
	connected_neighbors(i): every OTHER node tied to i in EITHER
	direction (the union of neighbors()/neighbors_in()) - for an
	undirected network this is just neighbors(i) (already symmetric),
	for a directed one it is the real set union, used by
	calculate_triadcensus() below to walk only nodes that could
	possibly form a non-null dyad with i.
*/
real matrix `NWdef'::connected_neighbors(real scalar i){
	if (!isdirect) return(neighbors(i))
	return(uniqrows(neighbors(i) \ neighbors_in(i)))
}

/*
	calculate_assortativity_pairs(attr): builds the symmetrized,
	edge-doubled (attr[i], attr[j], w_ij) triple list Newman's (2002)
	assortativity coefficient needs - every tied pair {i,j} (in either
	direction, via connected_neighbors(), matching this package's own
	established convention for measures with no natural directed
	generalization - the same reasoning `nwclustering`/`nwclique`
	already apply) contributes both (attr[i],attr[j]) and
	(attr[j],attr[i]) rows, so the Pearson correlation of the first two
	columns (computed by the caller, nwassortativity.ado, via Mata's
	own `correlation()') is exactly Newman's r regardless of edge
	traversal order. `attr' is any per-node numeric vector - the
	caller passes each node's own connected-degree for the (default)
	degree-assortativity case, or an arbitrary node attribute
	otherwise; this method itself is agnostic to which.

	Column 3 (tie weight): added for the Leung & Chau (2007) weighted
	assortativity extension (`nwassortativity, weighted`) - r_w is
	exactly the WEIGHTED Pearson correlation of the same two attribute
	columns, using each pair's own tie weight as the correlation
	weight (not a different pair-construction). Reads `edge_weight(i,j)`
	when that direction has a tie, falling back to `edge_weight(j,i)`
	otherwise - the same "whichever direction connects them" logic
	`connected_neighbors()` itself already uses to decide reachability,
	extended to also read that direction's own weight. On a binary
	(unweighted) network every present tie has weight 1, so weighting
	by column 3 is a no-op and r_w reduces to exactly the unweighted r.
*/
real matrix `NWdef'::calculate_assortativity_pairs(real colvector attr){
	real scalar n, i, k, m, cnt, j
	real colvector Nci
	real matrix pairs

	n = get_nodes()
	m = 0
	for (i=1; i<=n; i++) m = m + rows(connected_neighbors(i))

	pairs = J(m, 3, .)
	cnt = 0
	for (i=1; i<=n; i++){
		Nci = connected_neighbors(i)
		for (k=1; k<=rows(Nci); k++){
			cnt++
			j = Nci[k]
			pairs[cnt,1] = attr[i]
			pairs[cnt,2] = attr[j]
			pairs[cnt,3] = (has_edge(i,j) ? edge_weight(i,j) : edge_weight(j,i))
		}
	}
	return(pairs)
}

/*
	Weighted Pearson correlation of columns 1-2 of `pairs', weighted by
	column 3 - the Leung & Chau (2007) weighted assortativity formula,
	r_w = weighted-Pearson-correlation(X, Y; w). Written out directly
	(weighted mean -> weighted covariance/variance -> ratio) rather than
	relying on Mata's own mean()/variance() optional weight arguments,
	so the exact formula being applied is visible and auditable here,
	not implicit in a built-in's own documented-elsewhere convention.
*/
real scalar WeightedPearsonCorr(real matrix pairs){
	real colvector x, y, w
	real scalar wsum, xbar, ybar, covxy, varx, vary

	x = pairs[,1]
	y = pairs[,2]
	w = pairs[,3]
	wsum = sum(w)
	xbar = sum(w :* x) / wsum
	ybar = sum(w :* y) / wsum
	covxy = sum(w :* (x :- xbar) :* (y :- ybar)) / wsum
	varx = sum(w :* (x :- xbar):^2) / wsum
	vary = sum(w :* (y :- ybar):^2) / wsum
	return(covxy / sqrt(varx * vary))
}

/*
	PERFORMANCE FIX: the original formula above (kept in git history)
	computed the 16-type MAN census via matrix POWERS of E's own
	complement, Ecompl - the indicator of NON-adjacent pairs. Ecompl is
	dense even for a very sparse graph (almost every pair of nodes is
	non-adjacent), so every one of its matrix products (including two
	genuine TRIPLE products, Ecompl^3 and M^3) is an unavoidably dense
	O(n^3) computation - confirmed directly: at n=10,000 this did not
	complete in several minutes and consumed multiple GB of RAM, unlike
	e.g. nwburt's/nwconstraint's own dense-matrix formulas (unit
	111/112), which were fast via BLAS alone since the DENSE matrices
	involved there were only n-by-n, not effectively all-ones. No
	amount of vectorizing the existing formula can fix this - it needs
	a genuinely different algorithm that never materializes anything
	over non-adjacent pairs, following the same idea as Batagelj &
	Mrvar's (2001) subquadratic triad census: count directly only the
	triads with at least one tie (bounded by the network's own edges
	and degrees), then get the astronomically more numerous all-null
	triad count (003) by subtracting from C(n,3) - a closed form -
	rather than ever enumerating it.

	Two passes classify every non-empty triad exactly once:
	- Pass A (exactly one tied dyad, e.g. i-j tied, i-k and j-k both
	  null): for every tied pair (i,j), the number of third vertices k
	  with no tie to EITHER i or j is n - cdeg(i) - cdeg(j) +
	  |connected_neighbors(i) INTERSECT connected_neighbors(j)| (by
	  inclusion-exclusion, cdeg() being connected_neighbors()'s own
	  count) - this fully determines the count without ever visiting
	  an individual k. Whether it lands in "012" or "102" depends only
	  on (i,j)'s own dyad state (asymmetric vs mutual).
	- Pass B (two or three tied dyads): for every vertex v and every
	  UNORDERED pair {u,w} drawn from v's own connected neighbors (the
	  same "walk each node's own neighborhood" idiom as
	  calculate_burt()/calculate_constraint_dyadic() above, bounded by
	  sum of degree^2), classify the full triad {v,u,w} via all three
	  of its own dyad states. A triad with exactly 2 tied dyads has a
	  unique "hub" vertex (the one common to both tied dyads) and so is
	  generated exactly once this way; a triad with all 3 dyads tied is
	  generated once per vertex acting as hub (3 times total) - the
	  final tally for those all-3-tied types is divided by 3
	  accordingly.
	Classifying a triad from its 3 dyad states (each in {null,
	asym-forward,asym-backward,mutual}, 4^3=64 combinations) uses a
	fixed lookup table built directly from this method's OWN prior,
	verified-correct dense formula (evaluated once on all 64 minimal
	3-node cases and recorded) - not re-derived from first principles,
	specifically to avoid any risk of misremembering which of several
	similarly-named directional sub-types (e.g. 021D/021U/021C) a given
	pattern belongs to.

	Verified against the original dense formula (kept in git history)
	across 300 random directed/undirected networks (n=4-40, including
	two-mode and disconnected cases) - exact match on all 16 counts
	every time. n=10,000 (50k edges, density 0.001): previously did not
	complete - now under 3 seconds.
*/
real matrix `NWdef'::calculate_triadcensus(){
	real matrix TRIADLU, cdeg, mark, Nci, Ncj, Ncv
	real scalar n, i, j, k, v, a, b, u, w, stamp, coij, countA, sij, key, tix
	real matrix NcList
	real rowvector tally
	pointer(real colvector) colvector NcP

	TRIADLU = (1,2,2,8,2,4,5,9,2,5,3,10,8,9,10,15,2,5,4,9,3,6,6,11,5,7,6,13,10,13,12,14,2,3,5,10,5,6,7,13,4,6,6,12,9,11,13,14,8,10,9,15,10,12,13,14,9,13,11,14,15,14,14,16)

	n = get_nodes()
	NcP = J(n,1,NULL)
	cdeg = J(n,1,0)
	for (i=1; i<=n; i++){
		NcP[i] = &(connected_neighbors(i))
		cdeg[i] = rows(*NcP[i])
	}

	tally = J(1,16,0)
	mark = J(1,n,0)
	stamp = 0

	// Pass A: triads with exactly one tied dyad.
	for (i=1; i<=n; i++){
		Nci = *NcP[i]
		for (a=1; a<=rows(Nci); a++){
			j = Nci[a]
			if (j <= i) continue
			stamp++
			mark[Nci] = J(1,rows(Nci),stamp)
			Ncj = *NcP[j]
			coij = sum(mark[Ncj] :== stamp)
			countA = n - cdeg[i] - cdeg[j] + coij
			if (dyadstate(i,j) == 3) tally[8] = tally[8] + countA
			else tally[2] = tally[2] + countA
		}
	}

	// Pass B: triads with two or three tied dyads.
	for (v=1; v<=n; v++){
		Ncv = *NcP[v]
		for (a=1; a<=rows(Ncv)-1; a++){
			u = Ncv[a]
			for (b=a+1; b<=rows(Ncv); b++){
				w = Ncv[b]
				// canonicalize to i<j<k, matching how TRIADLU was built
				if (v<u & v<w){
					i=v; j=min((u,w)); k=max((u,w))
				}
				else if (u<v & u<w){
					i=u; j=min((v,w)); k=max((v,w))
				}
				else {
					i=w; j=min((v,u)); k=max((v,u))
				}
				sij = dyadstate(i,j)
				key = sij*16 + dyadstate(i,k)*4 + dyadstate(j,k)
				tix = TRIADLU[key+1]
				tally[tix] = tally[tix] + 1
			}
		}
	}
	// all-3-tied types (030T,030C,120D,120U,120C,210,300) were each
	// generated once per hub vertex, i.e. 3 times.
	tally[6] = tally[6]/3;  tally[7] = tally[7]/3
	tally[11] = tally[11]/3; tally[12] = tally[12]/3; tally[13] = tally[13]/3
	tally[14] = tally[14]/3; tally[16] = tally[16]/3

	tally[1] = (n*(n-1)*(n-2)/6) - sum(tally[2..16])

	return((tally[1],tally[2],tally[3],tally[4],tally[5],tally[6],tally[7],tally[8],tally[9],tally[10],tally[11],tally[12],tally[13],tally[14],tally[15],tally[16]))
}

/*
	Update edge matrix given a list of nodes connecting to node i
*/
void `NWdef'::connect_edge(real scalar i, real rowvector rj) {
	// General validation-stage finding (see docs/CERTIFICATION.md): no
	// live caller currently exists (confirmed via grep), but this method
	// read/wrote `edge' directly with no dense guard, unlike every other
	// dense-touching method in this class - would silently index into an
	// empty/wrong-sized matrix for a sparse-natively-built network.
	ensure_dense_built()
	edge[i, rj] = J(1, cols(rj), 1)
	if(!isdirect) {
		edge[rj', i] = J(cols(rj), 1, 1)
	}
	sparse_built = `False'
}

/*
	Add a node. `mode' is an OPTIONAL trailing argument (harmonisation
	unit 158) - a genuinely isolate node being added to a TWO-MODE
	network needs its own mode recorded, or it silently defaults to
	mode "1" regardless of the caller's intent (confirmed as a real,
	previously-documented gap: nwaddnodes.ado's own help header stated
	"does not offer a way to choose which mode the new (isolate) nodes
	belong to - not recommended for two-mode networks until that is
	clarified/documented"). Declared WITHOUT `scalar' - Mata forbids
	`| class T scalar' as an optional argument, but a plain `string
	scalar' IS a legal optional Mata argument type (that restriction is
	specific to CLASS scalars, confirmed directly during the bipartite
	ERGM work, docs/CERTIFICATION.md unit 155) - an omitted `mode'
	arrives as an empty string "", handled below by falling back to the
	pre-existing "1" default, so every existing 1-argument call site
	(this method's own prior signature) keeps working unchanged.
*/
void `NWdef'::add_node(string scalar s, | string scalar mode) {
	real scalar idx, size
	idx = first_index_match(nodes, s)
	if(idx > 0) {
		error_handle("`vlNWdef': node name already exists.",
			`errNodeDupName')
	}
	// If the caller is requesting a specific mode for the new node,
	// force `modes' to its own lazy-initialized size FIRST (one entry
	// per EXISTING node, get_modes()'s own "1" default) before
	// appending - otherwise, on a network whose `modes' has never yet
	// been read (cols(modes)==0, the ordinary un-initialized state for
	// a freshly-built two-mode network), the requested mode would be
	// silently discarded below (the `cols(modes) > 0' guard would skip
	// recording it entirely) until some LATER get_modes() call lazily
	// initialized the WHOLE array to "1", including this node,
	// clobbering the caller's own explicit request.
	if (mode != "" & cols(modes) == 0) get_modes()
	// General validation-stage finding (see docs/CERTIFICATION.md): this
	// method's only live caller is nwaddnodes.ado - but it read/wrote
	// `edge' directly with no dense guard, unlike every other
	// dense-touching method in this class, and would have silently
	// concatenated onto an empty/wrong-sized matrix for a
	// sparse-natively-built network regardless.
	size = cols(nodes)
	if (edge_dense_built == `False' & sparse_built == `True' & is2mode != 1){
		// stored ties only: the new node has no ties, so only the row pointers grow
		ensure_sparse_built()
		nodes = (nodes, s)
		nodesvar = (nodesvar, strtoname(s))
		rowptr = (rowptr \ rowptr[rows(rowptr)])
		if (rows(rowptr_in) > 0) rowptr_in = (rowptr_in \ rowptr_in[rows(rowptr_in)])
	}
	else {
		ensure_dense_built()
		nodes = (nodes, s)
		nodesvar = (nodesvar, strtoname(s))
		edge = (edge, J(size, 1, 0)\J(1, size+1, 0))
		// the diagonal of a network without self-loops is missing, also for the new node (a stored 0 there
		// looked like a self-loop value to code reading the matrix directly)
		if (isselfloop != 1) edge[size+1, size+1] = .
		sparse_built = `False'
	}
	// `modes' was never extended here - genuinely harmless while `modes'
	// itself is still empty (get_modes()'s own lazy-init sizes it fresh
	// off get_nodes() on first read, whenever that happens), but once
	// modes had ALREADY been populated (e.g. by an earlier nwset() call)
	// this left it permanently undersized relative to `nodes' - any
	// later get_modes_labeled_string() call (nwsummarize, nwsync, ...)
	// then indexes past its end and errors "subscript invalid" (3301).
	// Found via a real, previously-masked bug: nwaddnodes.ado used to
	// always auto-call nwload() right after add_node(), and nwload's own
	// chain happened to rebuild `modes' from scratch as a side effect,
	// silently papering over the undersized array - once nwaddnodes
	// stopped auto-loading by default (the xvars-consistency unit), the
	// latent bug in add_node() itself finally surfaced. New nodes default
	// to mode "1" when `mode' is omitted (empty string) - the same
	// single-mode default get_modes() itself uses - otherwise the
	// caller's own requested mode is recorded verbatim.
	if (cols(modes) > 0) {
		modes = (modes, (mode=="" ? "1" : mode))
	}
}

/*
	Cleanup of the network
*/
void `NWdef'::zap() {
	name = ""
	if (ext != NULL) {
		ext->label = ""
		ext->caption = ""
	}
	nodes = J(0, 0, "")
	modes = J(0, 0, "")
	edge  = J(0, 0, 0)
	isdirect = `False'
	is2mode   = `False'
	isvalued = `False'
	sparse_built = `False'
	rev_pending = 0
}

/*
	Print out network information
*/
void `NWdef'::dumper(string scalar prefix) {
	real scalar i, j, size 
	string scalar s
	
	// name
	printf(prefix)
	printf("name: %s\n", name)
	
	// label
	printf(prefix)
	printf("label: %s\n", get_label())

	// isdirect
	if(isdirect) {
		s = "true"
	}
	else {
		s = "false"
	}
	printf(prefix)
	printf("direct: %s\n", s)

	size = cols(nodes)
	printf(prefix)
	printf("size: %g\n", size)
	
	// is2mode
	if(is2mode) {
		s = "true"
	}
	else {
		s = "false"
	}
	printf(prefix)
	printf("mode: %s\n", s)

	if(is2mode) {
		printf(prefix)
		printf("mode:")
		for(i=1; i<cols(modes); i++) {
			printf("%s; ", modes[i])  
		}
		if(cols(modes) != 0) {
			printf("%s", modes[cols(modes)])  		
		}
		printf("\n")
	}

	// nodes
	printf(prefix)
	printf("nodes:")
	for(i=1; i<size; i++) {
		printf("%g.%s; ", i, nodes[i])  
	}
	if(size != 0) {
		printf("%g.%s", size, nodes[size])  		
	}
	printf("\n")

	// edges
	// General validation-stage finding (see docs/CERTIFICATION.md): this
	// debug-only dump (invoked manually, e.g. `__nw.nws.dumper()`, no .ado
	// command calls it) read `edge' directly with no dense guard - would
	// have silently printed "no edges" for every node on a sparse-
	// natively-built network instead of erroring or reflecting reality.
	ensure_dense_built()
	printf(prefix)
	printf("edges:\n")

	for(i=1; i<=size; i++) {
		printf(prefix)
		printf("  %g.%s: ", i, nodes[i])
		for(j=1; j<=size; j++) {
			if(edge[i, j] != 0 & edge[i,j] != .) { 
				printf("%g.%s;", j, nodes[j])
			}
		}
		printf("\n")
	}
	printf("\n")
}
/* -------------------------------------------------------------------- */

/* -------------------------------------------------------------------- */
/* 
	Version 1 definition of networks
		names[i] is the name of the networks
		pdefs[i] points to network definition
*/
class `NWsdef' {
	string rowvector 				names
	pointer(class `NWdef' scalar) rowvector 	pdefs
	real scalar number  // number of networks in memory
	pointer(class nw_def scalar) scalar pcurrent
    `BOOL' datasync // flag for -_nwdatasync- on/off
    
	
//!! methods:
	void zap()
	void create()	
	void create_by_name()
	void add()
	void add_existing()
	real append()
	void dumper()
	void update_number()
	void delete_index()
	void delete_name()
	void rename()
	real scalar get_number()
	real scalar get_index_of() 	// return the index of a network with a name
	string scalar get_names()
	void make_current()
	void make_current_from_name()
	
	real scalar get_index_of_current()
	string scalar get_current_name()
	real scalar get_max_nodes()
	string scalar get_valid_name()
	void drop_current_nodesvar()
	void generate_current_nodesvar()
	void duplicate()
	void drop()
	
	void set_datasync()
	real get_datasync()
	
	//void preserve()
}


void `NWsdef'::set_datasync(real onoff){
	datasync = onoff
}

real `NWsdef'::get_datasync(){
    if (datasync == .){
        set_datasync(1)
    }
    return(datasync)
}

void `NWsdef'::drop_current_nodesvar(){
	real scalar i
	for (i = 1; i<= cols(pcurrent->nodesvar); i++){
		stata("capture drop " + pcurrent->nodesvar[i])
	}
}

void `NWsdef'::generate_current_nodesvar(){
	real scalar i

	for (i = 1; i<= cols(pcurrent->nodesvar); i++){
		stata("capture gen " + pcurrent->nodesvar[i] + " = .")
	}
}

void `NWsdef'::zap(){
	real scalar n
	n = cols(names)
	names = J(0, 0, "")
	pdefs = NULL
	number = 0
}

string scalar `NWsdef'::get_valid_name(string scalar s){
	real scalar i, suffix
	string scalar snew

	if (rows(names) == 0) {
		return(s)
	}
	
	snew = s
	suffix = 1
	i = first_index_match(names, s)
	
	// the suggestion stays a valid name of at most 32 characters: the base is shortened to make room for the suffix
	if (i != 0) {
		snew = nw_suffixed_name(s, suffix)
		while (first_index_match(names, snew)!= 0) {
			suffix = suffix + 1
			snew = nw_suffixed_name(s, suffix)
		}
	}
	return(snew)
}

string scalar nw_suffixed_name(string scalar s, real scalar suffix){
	string scalar suf

	suf = "_" + strofreal(suffix)
	return(usubstr(s, 1, max((1, 32 - strlen(suf)))) + suf)
}

/* stops with error 198 unless s can be a network name (a valid Stata name: 1 to 32 characters, letters, digits and _) */
void nw_assert_netname(string scalar s){
	// the list of _nwreservedname.ado: other commands would read such a name as something else
	if (anyof(("_all", "_n", "_N", "_pi", "_cons", "_rc", "_b", "_coef", "_se", "_pred", "_skip", "if", "in", "using", "with", "_nwnode", "_nwinclude", "byte", "int", "long", "float", "double", "strL"), s) | regexm(s, "^str[0-9]+$")) {
		errprintf("%s is a reserved word and cannot be the name of a network\n", s)
		exit(198)
	}
	if (!st_isname(s)) {
		errprintf("network name %s is invalid: a network name must be a valid Stata name (1 to 32 characters; letters, digits and _; not starting with a digit; not a reserved word such as _all)\n", s)
		exit(198)
	}
}

/*
	Get number of largest network
*/
real scalar `NWsdef'::get_max_nodes(){
	real scalar n, m, i
	
	n = 0
	for (i = 1; i<= 1; i++){
		n = max((n,pdefs[i]->get_nodes()))
	}
	return(n)
}

/*
	Get index of current network
*/
real scalar `NWsdef'::get_index_of_current(){
	string scalar s

	s = pcurrent->get_name()
	return(first_index_match(names, s))
}

/*
	Get name of current network
*/
string scalar `NWsdef'::get_current_name(){

	if (strpos(get_names(),pcurrent->get_name()) == 0) {
		make_current_from_name(tokens(get_names())[1])
		//make_current_from_name(ustrword(get_names(),1))
	}
	return(pcurrent->get_name())
}

/*
	Make current network from index i
*/
void `NWsdef'::make_current(real scalar i){
	pcurrent = pdefs[i]
}

/*
	Make current network from name s
*/
void `NWsdef'::make_current_from_name(string scalar s){
	real scalar i 
	
	i = first_index_match(names, s)
	make_current(i)
}

/*
	Get string with list of all networks
*/
string scalar `NWsdef'::get_names(){
	// " name1 name2 ..." (with the leading blank every caller expects); invtokens() instead of one concatenation per network
	if (cols(names) == 0) return("")
	return(" " + invtokens(names))
}

/* 
	Rename network oldname and call it newname
*/
void `NWsdef'::rename(string scalar oldname, string scalar newname){
	real scalar i

	i = first_index_match(names, oldname)

	if(i==0) {
		error_handle("Network name " + oldname + " does not exist. " , `errNWsNotFound')
	}
	nw_assert_netname(newname)
	names[i] = newname
	pdefs[i]->set_name(newname)
}

/*
	Delete network with index i
*/
void `NWsdef'::delete_index(real scalar i){
	real scalar size
	real matrix k
	
	size = cols(names)
	if(i == 0 | i > size) {	
		error_handle("`NWsdef':network not found", `errNWsNotFound')
	}
	
	k = J(1,size,1)
	k[i] = 0
	pdefs = select(pdefs, k)
	names = select(names, k)
	number = number - 1
}

/*
	Delete network with name s
*/
void `NWsdef'::delete_name(real scalar s){
	delete_index(first_index_match(names,s))
}


/* 
	Get index of a network with a particular name s
*/
real scalar `NWsdef'::get_index_of(string scalar s){
	return(first_index_match(names, s))
}

/*
	Update number of networks
*/
void `NWsdef'::update_number() {
	number = cols(pdefs)
}

/*
	Get number of networks
*/
real scalar `NWsdef'::get_number() {
	return(cols(names))
}

/*
	Create n networks 
*/
void `NWsdef'::create(real scalar n) {
	real scalar i 
	
//!! do we want an upper limit ??
	if(n <= 0) {	
		error_handle("`NWsdef':the number of networks must be positive", `errNWsCrete')
	}
	
	names =  "`cDftNWpef'" :+ strofreal((1..n))
	pdefs = J(1, n, NULL)
	for(i=1; i<=n; i++) {
		pdefs[i] = &(`NWdef'())
		pdefs[i]->set_name(names[i])
	}
	if (_st_varindex("`nw_nodename'") == .) {
		st_addvar("str40","`nw_nodename'")
	}
}

/*
	Create networks by name
*/
void `NWsdef'::create_by_name(string rowvector s) {
	real scalar n, i, v

	n = cols(s)
//!! do we need an upper limit ??
	if(n <= 0) {	
		error_handle("`NWsdef':the number of networks must be positive", `errNWsCreate')
	}	

	names = s	
	pdefs = J(1, n, NULL)
	for(i=1; i<=n; i++) {
		pdefs[i] = &(`NWdef'())
		pdefs[i]->set_name(names[i])
	}
	if (_st_varindex("`nw_nodename'") == .) {
		v= st_addvar("str40","`nw_nodename'")
	}
}

/*
	Add one network
*/


real `NWsdef'::append(pointer(class `NWs') scalar newnws){
	string matrix s
	real scalar c1, c2

	s = (this.names'\ ((*newnws).nws.names)')
	c1 = cols(this.pdefs)
	c2 = cols((*newnws).nws.number)
	
	if (rows(uniqrows(s)) == c1 + c2){
		pdefs = (pdefs, (*newnws).nws.pdefs)
		names = (names, (*newnws).nws.names)
		number = cols(pdefs)
		return(1)
	}
	else {
		return(0)
	}
}

void `NWsdef'::add_existing(pointer(class `NWdef' scalar) scalar nw){
	real scalar size
	
	add((*nw).get_name())
	size = cols(pdefs)
	pdefs[size] = nw
}


void `NWsdef'::add(string scalar s) {

	real scalar i, size
	// a network name is used as a Stata name (nwunab resolves network lists as variable names); a longer or
	// otherwise invalid name made every network unreachable ("Network _all not found")
	nw_assert_netname(s)
	if (rows(names) > 0){
		i = first_index_match(names, s)
	}
	else {
		i = 0
		names = s
	}
	if(i>0) {
		error_handle("Network name already exists" , `errNWsExists')
	}

	if (rows(names) > 0){
		names = (names, s)
	}
	else {
		names = s
	}

	pdefs = (pdefs, NULL)
	size = cols(pdefs)
	pdefs[size] = &(`NWdef'())
	pdefs[size]->set_name(names[size])
	pcurrent = pdefs[size]
}

/*
	Drop a network
*/
void `NWsdef'::drop(string scalar netname){
	real scalar i, size
	real matrix k
	
	i = first_index_match(names, netname)
	size = cols(names)
	
	if (i <= size) {
		k = J(1, size, 1)
		k[1,i] = 0
		names = select(names, k)
		pdefs = select(pdefs, k)
	}
}
	
/* 
	Add a duplicate of a network
*/

void `NWsdef'::duplicate(string scalar netname, string scalar new_netname){
	real scalar i, size
	real matrix el
	
	names = (names, new_netname)
	i = first_index_match(names, netname)
	pdefs = (pdefs, NULL)
	size = cols(pdefs)
	pdefs[size] = &(`NWdef'())
	pdefs[size]->set_name(new_netname)
	if (pdefs[i]->is_dense_built() == 0){
		// a network that only exists as its ties (nwfromedge and the like):
		// copy the ties, never the N x N matrix
		pdefs[size]->set_nodenames(pdefs[i]->get_nodenames())
		pdefs[size]->set_selfloop(pdefs[i]->is_selfloop_boolean())
		el = pdefs[i]->edgelist()
		pdefs[size]->set_edge_from_triplets(el[,1], el[,2], el[,3], 1)
	}
	else {
		pdefs[size]->set_edge(pdefs[i]->get_matrix_copy())
		pdefs[size]->set_nodenames(pdefs[i]->get_nodenames())
	}
	
	if (pdefs[i]->is_2mode_boolean()){
		pdefs[size]->set_modes(pdefs[i]->get_modes())
	}
	
	pdefs[size]->set_nodesvar(pdefs[i]->get_nodesvar())
	pdefs[size]->set_selfloop(pdefs[i]->is_selfloop_boolean())
	pdefs[size]->set_directed(pdefs[i]->is_directed_boolean())
	pdefs[size]->set_valued(pdefs[i]->is_valued_boolean())
	pdefs[size]->set_2mode(pdefs[i]->is_2mode_boolean())

	pdefs[size]->set_label(pdefs[i]->get_label())
	pdefs[size]->set_caption(pdefs[i]->get_caption())
	// the level labels of a two-mode network (shown by nwsummarize) travel with the copy
	pdefs[size]->set_description_mode1(pdefs[i]->get_description_mode1())
	pdefs[size]->set_description_mode2(pdefs[i]->get_description_mode2())
	make_current(size)

}

/*
	Print out network information 
*/
void `NWsdef'::dumper() {
	real scalar i 
	for(i=1; i<=cols(names); i++) {
		printf("Network %s:\n", names[i])
		pdefs[i]->dumper("	")
	}
}

/* -------------------------------------------------------------------- */
/* 
	Version 1 definition of derived-across-network datasig
*/
class `NWsder' {
	string scalar datasig		// used by -_nwdatasync-
//!! methods:
}

/* -------------------------------------------------------------------- */
/* 
	Version 1 interface routines for interactive session
*/
class `NWs' scalar nws_create()
{
	class `NWs'  scalar a

	return(a)
}
end

/* -------------------------------------------------------------------- */
/*
	Registry readers that return many properties of one network in ONE Mata statement.
	Every interactive Mata statement that names a class member or a library function costs time proportional to the
	number of live network objects (about 0.5 microseconds per stored network and statement: the identifiers are resolved
	against all class instances); the same calls inside a compiled function are free. _nwsyntax.ado used nine such
	statements and _nwname.ado twenty-six for every command call, which made creating k networks cost O(k^2).
	Each function does exactly what the statements it replaces did, in the same order.
*/
mata:
// the locals that _nwsyntax.ado sets from the network with index id (its former nine separate statements)
void nwf_syntax_info(real scalar id)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n

	p = findexternal("__nw")
	n = p->nws.pdefs[id]
	st_local("directed", n->is_directed())
	st_local("valued", n->is_valued())
	st_local("nodes", strofreal(n->get_nodes()))
	st_local("selfloops", n->is_selfloop())
	st_local("is2mode", n->is_2mode())
	st_local("istemporal", n->is_temporal())
	st_local("temporaltype", n->get_temporal_type())
	st_local("datasync", strofreal(p->nws.get_datasync()))
	st_local("labs", nw_labs_string(n->get_nodenames()))
}

// the r() results that _nwname.ado returns for the network with index id (its former statements, in the same order)
void nwf_nwname_ret(real scalar id)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n

	p = findexternal("__nw")
	n = p->nws.pdefs[id]
	st_numscalar("r(id)", id)
	st_global("r(netname)", n->get_name())
	st_global("r(name)", n->get_name())
	st_global("r(vars)", n->get_nodesvar_string())
	st_numscalar("r(nodes)", n->get_nodes())
	st_global("r(mode2)", n->is_2mode())
	st_global("r(selfloop)", n->is_selfloop())
	st_numscalar("r(selfloops)", n->get_selfloops_number())
	st_global("r(directed)", n->is_directed())
	st_global("r(valued)", n->is_valued())
	st_global("r(title)", n->get_label())
	st_global("r(caption)", n->get_caption())
	st_numscalar("r(missing_edges)", n->get_missing_edges())
	st_global("r(labs)", nw_labs_string(n->get_nodenames()))
	st_global("r(modes)", n->get_modes_labeled_string())
	st_numscalar("r(nodes1)", n->get_nodes_mode1())
	st_numscalar("r(nodes2)", n->get_nodes_mode2())
	st_global("r(mode1desc)", n->get_description_mode1())
	st_global("r(mode2desc)", n->get_description_mode2())
	st_global("r(provenance)", n->get_provenance())
	st_global("r(temporal)", n->is_temporal())
	st_global("r(temporaltype)", n->get_temporal_type())
	st_global("r(timevar)", n->get_timevar())
	st_global("r(startvar)", n->get_startvar())
	st_global("r(endvar)", n->get_endvar())
	st_global("r(eventtimevar)", n->get_eventtimevar())
}

// _nwname.ado, a call without any new...() option: resolve netname and id (as the statements in _nwname.ado do) and set all r() results
void nwf_nwname_plain(string scalar netname, string scalar sid)
{
	pointer(class `NWs' scalar) scalar p
	real scalar id

	p = findexternal("__nw")
	st_rclear()
	if (netname == "" & sid == "") {
		id = p->nws.get_number()
	}
	else if (sid == "") {
		id = p->nws.get_index_of(netname)
	}
	else {
		id = strtoreal(sid)
	}
	st_local("netname", p->nws.pdefs[id]->get_name())
	st_local("id", strofreal(id))
	nwf_nwname_ret(id)
}

// nwunab/_nwsyntax: the first word of list that is certainly not a network, else "". Every word before it is the exact name of a
// stored network; the word is a plain Stata name (no wildcard, range or _all) of which no stored network name begins with it, so
// unab on the network names would say "not found" (r(111)) and nothing else. "" means: unknown, take the general route (unab).
string scalar nwf_unab_miss(string scalar list)
{
	pointer(class `NWs' scalar) scalar p
	string rowvector t
	real scalar i, n

	p = findexternal("__nw")
	if (p == NULL) return("")
	if (eltype(*p) != "class") return("")
	if (cols(p->nws.names) == 0) return("")
	t = tokens(list)
	for (i = 1; i <= cols(t); i++) {
		if (anyof(p->nws.names, t[i])) continue
		if (strpos(t[i], "*") | strpos(t[i], "?") | strpos(t[i], "~") | strpos(t[i], "-") | strpos(t[i], "$")) return("")
		if (t[i] == "_all" | !st_isname(t[i])) return("")
		n = strlen(t[i])
		if (any(substr(p->nws.names, 1, n) :== t[i])) return("")
		return(t[i])
	}
	return("")
}

// _nwsyntax.ado, named network: r(id) from the name; when found, also the locals of nwf_syntax_info() (local __nwsx_info is then 1)
void nwf_syntax_named(string scalar name, | real scalar setlist)
{
	pointer(class `NWs' scalar) scalar p
	real scalar id

	p = findexternal("__nw")
	id = first_index_match(p->nws.names, name)
	st_numscalar("r(id)", id)
	if (id == 0) {
		// local __nwsx_miss is 1 when nwunab would certainly say "not found" (see nwf_unab_miss()): _nwsyntax then stops at once
		st_local("__nwsx_miss", strofreal(nwf_unab_miss(name) != ""))
	}
	if (id > 0) {
		// the r() values nwunab leaves behind for a single exact name (commands read r(netlist) and r(networks) after _nwsyntax)
		if (setlist == 1) {
			st_global("r(netlist)", name)
			st_global("r(networks)", "1")
		}
		nwf_syntax_info(id)
		st_local("__nwsx_info", "1")
	}
}

// _nwsyntax.ado, no network named: the current network (locals _temp, r(id), and when found those of nwf_syntax_info())
void nwf_syntax_current()
{
	pointer(class `NWs' scalar) scalar p
	real scalar id

	p = findexternal("__nw")
	st_local("_temp", p->nws.get_current_name())
	id = p->nws.get_index_of_current()
	st_numscalar("r(id)", id)
	if (id > 0) {
		nwf_syntax_info(id)
		st_local("__nwsx_info", "1")
	}
}

// nwset.ado: the registry statements before a network is added (r(networks), r(names)) and the add itself
void nwf_add(string scalar name)
{
	pointer(class `NWs' scalar) scalar p

	p = findexternal("__nw")
	st_rclear()
	st_numscalar("r(networks)", p->nws.get_number())
	st_global("r(names)", p->nws.get_names())
	p->nws.add(name)
}

// nwdrop.ado: drop the listed networks; returns the number of networks left (what the nwset call that followed returned in r(networks))
real scalar nwf_drop(string scalar list)
{
	pointer(class `NWs' scalar) scalar p
	string rowvector t
	real scalar i

	p = findexternal("__nw")
	t = tokens(list)
	for (i = 1; i <= cols(t); i++) {
		p->nws.drop(t[i])
	}
	return(p->nws.get_number())
}

// nwset.ado, nwset, mat(M) name(N) with default node labels: everything that nwset does before the optional symmetrisation, in one
// statement. Returns 0 when the network was registered (local id is its index), else a code and NOTHING has been changed, and the
// caller takes the general route: 9 no registry, 1 matrix not square or empty, 2 name in use, 3 labels not unique.
real scalar nwf_nwset_mat(real matrix m, string scalar name, string scalar prefix, real scalar directed, real scalar selfloop, string scalar nodenamevar)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n
	string rowvector lab
	real matrix edge
	real scalar k, id

	p = findexternal("__nw")
	if (p == NULL) return(9)
	if (eltype(*p) != "class") return(9)
	k = rows(m)
	if (k != cols(m) | k == 0) return(1)
	if (rows(p->nws.names) > 0) {
		if (first_index_match(p->nws.names, name) > 0) return(2)
	}
	lab = (J(k, 1, prefix) + get_node_suffix(k))'
	lab = nw_rowlabels_or(lab, nodenamevar, p->nws.pdefs)
	if (cols(lab) != rows(uniqrows(vec(lab)))) return(3)
	edge = m
	st_rclear()
	st_numscalar("r(networks)", p->nws.get_number())
	st_global("r(names)", p->nws.get_names())
	p->nws.add(name)
	id = cols(p->nws.pdefs)
	st_local("id", strofreal(id))
	n = p->nws.pdefs[id]
	n->create_by_name_sparse(lab)
	n->set_name(name)
	n->set_edge_take(edge)
	n->set_directed(directed)
	n->set_selfloop(selfloop)
	return(0)
}

// nwset.ado: fill the network just added (index id) from the labels and the edge matrix (edge is taken, as set_edge_take() does)
void nwf_create_edge(real scalar id, string rowvector nodenames, real matrix edge, string scalar name, real scalar directed, real scalar selfloop)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n

	p = findexternal("__nw")
	n = p->nws.pdefs[id]
	n->create_by_name_sparse(nodenames)
	n->set_name(name)
	n->set_edge_take(edge)
	n->set_directed(directed)
	n->set_selfloop(selfloop)
}

// nwset.ado: valued flag (valmode 1: valued(), 2: unvalued() override) and the alignment of the node labels to the data rows
void nwf_create_finish(real scalar id, real scalar valmode, real scalar align, string scalar nodenamevar)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n

	p = findexternal("__nw")
	n = p->nws.pdefs[id]
	n->set_valued(n->check_valued())
	if (valmode == 1) n->set_valued(1)
	if (valmode == 2) n->set_valued(0)
	if (align) nw_align_to_rows(n, nodenamevar, p->nws.pdefs)
	nw_align_to_networks(n, p->nws.pdefs, nodenamevar)
}

// nwset.ado, nwset, mat(M) name(N) [undirected] [selfloop] [valued|unvalued] [replace] with default node labels: the whole
// registration in ONE statement (nwf_nwset_mat() followed by the symmetrisation of an undirected network and nwf_create_finish()).
// Returns 0 when the network was registered and finished (local id is its index);
//   6 when it was registered but must be symmetrised by nwsym (the data hold variables named like its nodes, which nwsym
//     rewrites): the caller runs  nwsym <name>  and then nwf_create_finish(id, valmode, 1, nodenamevar);
// anything else means that NOTHING has been changed and the caller takes the general route: 9 no registry, 1 matrix not square or
// empty, 2 name in use (and no replace), 3 labels not unique, 4 replace of the only stored network.
// valmode: 0 as given by the data (check_valued), 1 valued(), 2 unvalued().
real scalar nwf_nwset_mat_all(real matrix m, string scalar name, string scalar prefix, real scalar directed, real scalar selfloop, string scalar nodenamevar, real scalar replace, real scalar valmode)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n
	pointer(class `NWdef' scalar) rowvector others
	string rowvector lab
	real matrix edge
	real scalar k, id, inuse, hasvars

	p = findexternal("__nw")
	if (p == NULL) return(9)
	if (eltype(*p) != "class") return(9)
	k = rows(m)
	if (k != cols(m) | k == 0) return(1)
	inuse = 0
	if (rows(p->nws.names) > 0) {
		inuse = (first_index_match(p->nws.names, name) > 0)
	}
	if (inuse & !replace) return(2)
	if (inuse & cols(p->nws.names) == 1) return(4)
	nw_assert_netname(name)
	lab = (J(k, 1, prefix) + get_node_suffix(k))'
	// with replace, the network about to be replaced does not count
	if (inuse) others = select(p->nws.pdefs, p->nws.names :!= name)
	else others = p->nws.pdefs
	lab = nw_rowlabels_or(lab, nodenamevar, others)
	if (cols(lab) != rows(uniqrows(vec(lab)))) return(3)
	edge = m
	if (inuse) p->nws.drop(name)
	st_rclear()
	st_numscalar("r(networks)", p->nws.get_number())
	st_global("r(names)", p->nws.get_names())
	p->nws.add(name)
	id = cols(p->nws.pdefs)
	st_local("id", strofreal(id))
	n = p->nws.pdefs[id]
	n->create_by_name_sparse(lab)
	n->set_name(name)
	n->set_edge_take(edge)
	n->set_directed(directed)
	n->set_selfloop(selfloop)
	// replace: the general route ends with the r() values of _nwsyntax <name> (the quick route of a new name never did)
	if (inuse) {
		st_numscalar("r(id)", id)
		st_global("r(netlist)", name)
		st_global("r(networks)", "1")
	}
	if (!directed) {
		hasvars = (cols(n->get_nodesvar()) > 0 ? all(_st_varindex(n->get_nodesvar()) :!= .) : 0)
		if (hasvars) return(6)
		n->symmetrize("max")
	}
	nwf_create_finish(id, valmode, 1, nodenamevar)
	return(0)
}

// Bulk create: registers k networks that have the same properties in ONE statement, for loops that store many networks (simulation
// draws, permutations, generators with a number of draws). edges[j] points to the n x n matrix of network j (copied: the caller's
// matrices are not changed; each j needs a pointer of its own, &(expression), never &x of one variable), names[j] is its name, the node labels
// are prefix + 1..n (or the row labels of the data, as nwset, mat() does).
// Each network ends up exactly as after  nwset, mat(M) name(N) [undirected] [selfloop] [valued|unvalued]  (symmetrised by max when
// undirected). Not done here, left to the caller as after nwset: the note of  _nwdatasync, declare  (once for the batch, on the last
// name) and  nwload  (variables of the nodes). All names and matrices are checked before the first network is registered.
// Returns 0 when all are registered (local id is the index of the last one), else NOTHING has been changed: 9 no registry,
// 1 an edge matrix is not square or empty or sizes differ from names, 2 a name is in use or repeated, 3 labels not unique.
real scalar nwf_create_many(string rowvector names, pointer(real matrix) rowvector edges, string scalar prefix, real scalar directed, real scalar selfloop, string scalar nodenamevar, real scalar valmode)
{
	pointer(class `NWs' scalar) scalar p
	pointer(class `NWdef' scalar) scalar n
	string rowvector lab
	real scalar j, k, id, kk

	p = findexternal("__nw")
	if (p == NULL) return(9)
	if (eltype(*p) != "class") return(9)
	k = cols(names)
	if (k == 0 | cols(edges) != k) return(1)
	if (cols(uniqrows(names')') != k) return(2)
	for (j = 1; j <= k; j++) {
		kk = rows(*edges[j])
		if (kk != cols(*edges[j]) | kk == 0) return(1)
		if (rows(p->nws.names) > 0) {
			if (first_index_match(p->nws.names, names[j]) > 0) return(2)
		}
		nw_assert_netname(names[j])
	}
	for (j = 1; j <= k; j++) {
		kk = rows(*edges[j])
		lab = (J(kk, 1, prefix) + get_node_suffix(kk))'
		lab = nw_rowlabels_or(lab, nodenamevar, p->nws.pdefs)
		if (cols(lab) != rows(uniqrows(vec(lab)))) return(3)
	}
	for (j = 1; j <= k; j++) {
		kk = rows(*edges[j])
		lab = (J(kk, 1, prefix) + get_node_suffix(kk))'
		lab = nw_rowlabels_or(lab, nodenamevar, p->nws.pdefs)
		st_rclear()
		st_numscalar("r(networks)", p->nws.get_number())
		st_global("r(names)", p->nws.get_names())
		p->nws.add(names[j])
		id = cols(p->nws.pdefs)
		n = p->nws.pdefs[id]
		n->create_by_name_sparse(lab)
		n->set_name(names[j])
		n->set_edge(*edges[j])
		n->set_directed(directed)
		n->set_selfloop(selfloop)
		if (!directed) n->symmetrize("max")
		nwf_create_finish(id, valmode, 1, nodenamevar)
	}
	st_local("id", strofreal(id))
	return(0)
}

// The same for k matrices of one size stacked on top of each other (the j-th is rows (j-1)*n+1 .. j*n of M): the usual shape of the
// draws of a Mata loop. Returns what nwf_create_many() returns (and 1 when the rows of M are not k times its columns).
real scalar nwf_create_many_stacked(string rowvector names, real matrix M, string scalar prefix, real scalar directed, real scalar selfloop, string scalar nodenamevar, real scalar valmode)
{
	pointer(real matrix) rowvector pm
	real scalar j, k, nn

	k = cols(names)
	nn = cols(M)
	if (k == 0 | nn == 0 | rows(M) != k * nn) return(1)
	pm = J(1, k, NULL)
	for (j = 1; j <= k; j++) pm[j] = &(M[((j - 1) * nn + 1)::(j * nn), .])
	return(nwf_create_many(names, pm, prefix, directed, selfloop, nodenamevar, valmode))
}
end

/* -------------------------------------------------------------------- */
/*
	Shared network-layout primitives (distance/circlelayout/kklayout).

	Canonical home for these three: they are used by nwplot.ado's own
	layout dispatch (mds/mdsclassical/kk/etc.) AND by nwmovie.ado's
	per-wave transitioning layout, which needs to call kklayout()
	directly from a different .ado file. A Mata function defined inline
	inside one .ado file's own mata: block is not reliably callable from
	a different .ado file's own Mata code, even after the defining file
	has been auto-loaded via a real command call earlier in the same
	session - confirmed directly. This package's own reliable mechanism
	for cross-file-shared Mata code (e.g. the NWdef class above) is
	compiling it from unw_core.do into
	lib/lnwcommands.mlib via lib/build.do, so these three live here
	instead of in nwplot.ado.
*/

//Calculates the distance matrix in a discrete graph
//Distances between unconnecte nodes are indicated by "0"
capture mata: mata drop distance()
mata:
real matrix function distance(real matrix Net, | real scalar MaxDist)
{
	real scalar 	maxdist, ready,counter, maxcounter
	real matrix 	N1,Dist,Ntemp

	if (args()==2)
		maxcounter = MaxDist
	else
		maxcounter = rows(Net)-1

	// Undirected network
	Net = (Net + Net') :/ (Net + Net')
	_editmissing(Net, 0)

	N1 = Net
	Dist = Net	//Distance 1 matrix
	counter = 1
	ready = 0
	while (ready==0 & counter<maxcounter) {
		counter = counter + 1
		N1=(N1*Net)
		Ntemp = (Dist:==0):*(N1:>0):*counter
		if (sum(Ntemp)==0) ready = 1
		Dist = Dist:+Ntemp
	}
	//Dist = (Dist:==0):* (runiform(rows(Dist), cols(Dist))) :+ Dist
	maxdist = max(Dist)
	Dist = (Dist:==0):* (maxdist + 1) :+ Dist
	_diag(Dist, 0)
	return(Dist)
}
end

capture mata: mata drop circlelayout()
mata:
real matrix function circlelayout(real scalar N)
{
	real colvector 	V
	real matrix 	Coord
	real scalar 	xmax, ymax, CoordMax1, CoordMax2

	xmax = 100
	ymax = 100
	V= (1::N)
	Coord=J(N,2,.)

	Coord[.,1] = 0.5*xmax :+ 0.5:*xmax:*cos(V[.]:*(2*pi()/N))
	Coord[.,2] = 0.5*ymax :+ 0.5:*ymax:*sin(V[.]:*(2*pi()/N))

	CoordMax1 = max(Coord[.,1])
	CoordMax2 = max(Coord[.,2])
	Coord[.,1] = (((Coord[.,1] :/ CoordMax1)))
	Coord[.,2] = (((Coord[.,2] :/ CoordMax2)))
	Coord[.,1] = Coord[.,1] :+0.25
	return(Coord)
}
end

// Kamada-Kawai layout (layout(kk)), implemented via stress majorization
// (the Guttman transform / SMACOF update) rather than the original 1989
// paper's own Newton-Raphson local optimizer: both minimize the exact
// same energy function (sum over all pairs i,j of w_ij*(|Xi-Xj|-Dij)^2,
// w_ij = 1/Dij^2, Dij = graph-theoretic shortest-path distance) - this
// is the same "spring layout with graph-distance targets" family as
// nwplot.ado's own `frucht' layout, but using shortest-path distances as
// ideal spring lengths. Reuses `distance()' (above) for graph-theoretic
// shortest paths.
capture mata: mata drop nw_kk_native()
mata:
// kklayout()'s sweeps in native/nwgraph.c (ALG_KK_STRESS).  Pos holds the
// start coordinates and, when the status is 0, the result.  Status: 0 done,
// 1 two nodes coincided (the interpreted loop must run: it draws random
// numbers), -1 no plugin or the call failed.
real scalar nw_kk_native(real matrix M, real matrix Pos, real scalar Iter)
{
	real scalar n, m, nobs, status, junk
	real matrix T
	real colvector nz, ei, ej
	string scalar origframe

	if (!NativeGraphAvailable()) return(-1)
	n = rows(M)
	if (n < 2 | n > 60000) return(-1)
	T = M + M'
	nz = selectindex((vec(T) :!= 0) :& (vec(T) :< .))
	T = .
	if (length(nz) > 0) {
		ei = mod(nz :- 1, n) :+ 1
		ej = floor((nz :- 1) :/ n) :+ 1
	}
	else {
		ei = J(0, 1, 0)
		ej = J(0, 1, 0)
	}
	nz = .
	m = rows(ei)
	origframe = st_framecurrent()
	stata("capture frame drop __nwgraph_native")
	stata("frame create __nwgraph_native")
	st_framecurrent("__nwgraph_native")
	nobs = max((n, m, 1))
	st_addobs(nobs)
	junk = st_addvar("double", "v1")
	junk = st_addvar("double", "v2")
	junk = st_addvar("double", "v3")
	junk = st_addvar("double", "v4")
	junk = st_addvar("double", "v5")
	if (m > 0) st_store((1::m), ("v1","v2"), (ei, ej))
	st_store((1::n), ("v3","v4"), Pos)
	stata("capture program nwgraph_native, plugin using(" + char(34) + NativeGraphPluginPath() + char(34) + ")")
	stata("capture plugin call nwgraph_native v1 v2 v3 v4 v5, " + char(34) + "21 " + strofreal(n) + " 0 " + strofreal(m) + " " + strofreal(Iter) + char(34))
	status = -1
	if (st_numscalar("c(rc)") == 0) {
		status = st_data(1, "v5")
		if (status == 0) Pos = st_data((1::n), ("v3","v4"))
	}
	// distance() symmetrises and dichotomises its argument in place, which
	// the code after the sweeps (and the caller) rely on
	if (status == 0) {
		M = (M + M') :/ (M + M')
		_editmissing(M, 0)
	}
	st_framecurrent(origframe)
	stata("capture frame drop __nwgraph_native")
	return(status)
}
end

capture mata: mata drop kklayout()
mata:
real matrix function kklayout(real matrix M, real scalar Iter, | real matrix Start)
{
	real matrix D, W, Pos, delta
	real scalar V, i, j, t, wsum, dij, maxX, minX, maxY, minY, num_isol, k, status
	real rowvector numer, nonisolates

	V = rows(M)

	// `Start' (optional) warm-starts the iteration from a caller-given
	// configuration instead of a random jittered circle - used by
	// nwmovie's own per-wave layout mode, which feeds each wave's own
	// final positions in as the next wave's starting point, so
	// consecutive waves relax into nearby layouts (a real, visible
	// transition) rather than each wave's own layout being computed
	// completely independently (a plausible-looking but structurally
	// unrelated re-randomization every wave, since stress majorization
	// - like any local optimizer - generally converges to a DIFFERENT
	// local optimum from a different, unrelated starting point, even
	// for the identical or a very similar network). Same row/column
	// shape as `M' required; anything else (including the default,
	// omitted case) falls back to the same jittered-circle start every
	// other caller already gets.
	if (args() == 3 & rows(Start) == V & cols(Start) == 2) {
		Pos = Start
	}
	else {
		// same jittered-circle starting configuration convention as
		// netplotmds() above, not an arbitrary independent choice
		Pos = jumble(circlelayout(V))
	}

	// The distances and the sweeps in compiled code when the plugin is there
	// (same numbers; see nw_kk_native()); the interpreted code below runs
	// when it is not, or when two nodes coincide (it then draws random
	// numbers, which the plugin cannot).
	status = nw_kk_native(M, Pos, Iter)
	if (status != 0) {
		// the start configuration again: the failed attempt left it as it was
		D = distance(M)
		_diag(D, 0)

		// w_ij = 1/Dij^2, the standard Kamada-Kawai weighting (pairs that
		// should be far apart in the layout get proportionally less pull
		// toward their exact target distance than close pairs do)
		W = J(V, V, 0)
		for (i=1; i<=V; i++) {
			for (j=1; j<=V; j++) {
				if (i != j) W[i,j] = 1 / (D[i,j]^2)
			}
		}

	// Gauss-Seidel stress majorization: each node i is moved directly to
	// its own closed-form optimum given every OTHER node's CURRENT
	// position, using already-updated positions within the same sweep
	// (converges faster than a Jacobi sweep that only uses last
	// iteration's positions throughout)
	for (t=1; t<=Iter; t++) {
		for (i=1; i<=V; i++) {
			numer = J(1,2,0)
			wsum = 0
			for (j=1; j<=V; j++) {
				if (j != i) {
					delta = Pos[i,.] - Pos[j,.]
					dij = sqrt(delta*delta')
					if (dij < 1e-8) {
						// two nodes landed on the exact same point -
						// nudge apart with a tiny random direction so
						// the update below has a defined direction to
						// move along, instead of dividing by zero
						delta = (runiform(1,2):-0.5):*1e-6
						dij = sqrt(delta*delta')
					}
					numer = numer :+ W[i,j] :* (Pos[j,.] :+ D[i,j] :* (delta :/ dij))
					wsum = wsum + W[i,j]
				}
			}
			Pos[i,.] = numer :/ wsum
		}
	}
	}

	// rescale into this file's own established [~0.25,1.25] x [0,1]
	// plotting box, isolates pushed into their own column at x=1.5 -
	// the exact same isolate-aware convention netplotmds() uses (see
	// its own header comment), reused verbatim rather than reinvented
	nonisolates = ((rowsum(M) :+ colsum(M)') :!= 0)

	maxX = max(select(Pos[.,1], nonisolates))
	minX = min(select(Pos[.,1], nonisolates))
	maxY = max(select(Pos[.,2], nonisolates))
	minY = min(select(Pos[.,2], nonisolates))

	Pos[,1] = (nonisolates :*(Pos[,1]:-minX) :* (1 / (maxX-minX)) :+ 0.25) :+ ((nonisolates:==0) :* Pos[,1])
	Pos[,2] = (nonisolates :*(Pos[,2]:-minY) :* (1 / (maxY-minY))) :+ ((nonisolates:==0):*Pos[,2])

	num_isol = sum(nonisolates:==0)
	k = 1
	for (i=1; i<=V; i++) {
		if (nonisolates[i] == 0) {
			Pos[i,1] = 1.5
			Pos[i,2] = (k / num_isol)
			k = k + 1
		}
	}

	return(Pos)
}
end

/* -------------------------------------------------------------------- */
/*
	PUBLIC MATA API (help nwapi): a small, read-only, stable layer over the hidden classes `NWs' / `NWdef'.

	Rules of this section (see also help nwapi):
	  - every public function is called nwapi_*; internal helpers are called _nwapi_* and are not part of the API
	  - a network is addressed by its exact name (string); "" is the current network; no class pointer ever leaves
	  - every function checks its arguments and stops with a package return code (482 network not found, 485 node not
	    found or id out of range, 484 dense matrix refused, 198 invalid argument) and a readable message, never with a
	    raw Mata error from the class code
	  - nothing here changes a network (or the current network); results are copies
	  - a signature change (arguments, return type or orientation) is a breaking change: cscripts/test_nwapi.do
	    checks every signature; bump nwapi_version() only when the API generation changes incompatibly
	Keep the messages free of backtick characters: the source is expanded by Stata's macro processor.
*/
mata:

/* the API generation: 1 for the whole of nwcommands 3.x; it changes only with an incompatible change */
real scalar nwapi_version()
{
	return(1)
}

/* the registry of networks, or NULL when no network was ever created in this session (or after nwclear) */
pointer(class `NWs' scalar) scalar _nwapi_registry()
{
	pointer scalar q
	pointer(class `NWs' scalar) scalar p

	q = findexternal("__nw")
	if (q == NULL) return(NULL)
	if (eltype(*q) != "class") return(NULL)
	p = q
	return(p)
}

real scalar nwapi_count()
{
	pointer(class `NWs' scalar) scalar p

	p = _nwapi_registry()
	if (p == NULL) return(0)
	return(p->nws.get_number())
}

string colvector nwapi_names()
{
	pointer(class `NWs' scalar) scalar p

	p = _nwapi_registry()
	if (p == NULL) return(J(0, 1, ""))
	if (p->nws.get_number() == 0) return(J(0, 1, ""))
	return(vec(p->nws.names))
}

/* the exact name of the current network; stops with 482 when there is none */
string scalar nwapi_current()
{
	pointer(class `NWs' scalar) scalar p
	string scalar s

	p = _nwapi_registry()
	if (p == NULL) {
		errprintf("no network in memory\n")
		exit(`errNWsNotFound')
	}
	if (p->nws.get_number() == 0) {
		errprintf("no network in memory\n")
		exit(`errNWsNotFound')
	}
	if (p->nws.pcurrent != NULL) {
		s = p->nws.pcurrent->get_name()
		if (first_index_match(p->nws.names, s) > 0) return(s)
	}
	return(p->nws.names[1])
}

/* 1 if the network exists; nwapi_exists("") is 1 if any network is in memory (there is then a current network) */
real scalar nwapi_exists(| string scalar name)
{
	pointer(class `NWs' scalar) scalar p

	p = _nwapi_registry()
	if (p == NULL) return(0)
	if (args() == 0) return(p->nws.get_number() > 0)
	if (name == "") return(p->nws.get_number() > 0)
	return(first_index_match(p->nws.names, name) > 0)
}

/* the network object of name (exact) or of the current network (""), or a clean error; internal */
pointer(class `NWdef' scalar) scalar _nwapi_net(string scalar name)
{
	pointer(class `NWs' scalar) scalar p
	string scalar nm
	real scalar i

	// Mata passes arguments by reference: never assign to name (it would change the caller's variable)
	nm = name
	if (nm == "") nm = nwapi_current()
	p = _nwapi_registry()
	i = 0
	if (p != NULL) i = first_index_match(p->nws.names, nm)
	if (i == 0) {
		errprintf("network %s not found\n", nm)
		exit(`errNWsNotFound')
	}
	return(p->nws.pdefs[i])
}

real scalar nwapi_nodes(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->get_nodes())
}

real scalar nwapi_directed(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->is_directed_boolean() == 1)
}

real scalar nwapi_valued(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->is_valued_boolean() == 1)
}

real scalar nwapi_twomode(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->is_2mode_boolean() == 1)
}

real scalar nwapi_selfloops(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->is_selfloop_boolean() == 1)
}

/* 1 if the network was declared temporal (snapshots, intervals or events); the time data are not part of this API */
real scalar nwapi_temporal(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	return(q->is_temporal_boolean() == 1)
}

/* the node labels, one per node, as a column vector */
string colvector nwapi_nodelabels(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	if (q->get_nodes() == 0) return(J(0, 1, ""))
	return(vec(q->nodes))
}

/* the mode (1 or 2) of every node, as a column vector; all 1 for a one-mode network */
real colvector nwapi_modes(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s
	real scalar n

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	n = q->get_nodes()
	if (n == 0) return(J(0, 1, 1))
	if (q->is_2mode_boolean() != 1 | cols(q->modes) != n) return(J(n, 1, 1))
	return(strtoreal(vec(q->modes)))
}

/* the number of ties: arcs of a directed network, edges of an undirected one (each counted once; a self-loop counts once) */
real scalar nwapi_ties(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s
	real colvector r

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	q->ensure_sparse_built()
	if (q->is_directed_boolean() == 1) return(rows(q->colidx))
	r = q->csr_rows()
	return((rows(r) + sum(r :== q->colidx)) / 2)
}

/*
	The adjacency matrix (rows: senders, columns: receivers; the value of a tie, 1 in a network without values; 0
	where there is no tie), as a COPY without missing values. This differs from the matrix that nwtomata returns,
	which has missing cells where a tie is impossible (the diagonal of a network without self-loops, the dyads inside
	a mode of a two-mode network): here they are 0, so that A * A and sums work. Refused above the node limit of
	the dense matrix.
*/
real matrix nwapi_matrix(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s
	real scalar n
	real matrix e

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	n = q->get_nodes()
	if (n > `nw_max_dense_nodes') {
		errprintf("network %s has %g nodes; a dense %g x %g matrix would need about %g GB and is refused (more than %g nodes). Use nwapi_edgelist(), nwapi_neighbors() or nwapi_outdegree() instead, which never need the dense matrix.\n", q->get_name(), n, n, n, round((n * n * 8 / 1024^3) * 100) / 100, `nw_max_dense_nodes')
		exit(`errDenseTooLarge')
	}
	e = q->get_matrix_copy()
	// missing cells are not ties: the diagonal of a network without self-loops, and the dyads inside a mode of a two-mode network
	_editmissing(e, 0)
	return(e)
}

/*
	The ties as a matrix with three columns: sender, receiver (node numbers) and value (1 in a network without values),
	one row per tie, ordered by sender and then receiver. An undirected network lists each tie once, with
	sender <= receiver. No ties: a matrix with 0 rows and 3 columns.
*/
real matrix nwapi_edgelist(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s
	real colvector r, c, w, keep

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	q->ensure_sparse_built()
	r = q->csr_rows()
	c = q->colidx
	w = q->cweight
	if (q->is_directed_boolean() != 1) {
		keep = selectindex(r :<= c)
		if (rows(keep) == 0) return(J(0, 3, .))
		return((r[keep], c[keep], w[keep]))
	}
	if (rows(r) == 0) return(J(0, 3, .))
	return((r, c, w))
}

/* the number of ties each node sends (loops count once), as a column vector, one row per node */
real colvector nwapi_outdegree(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	if (q->get_nodes() == 0) return(J(0, 1, .))
	return(vec(q->get_outdegree(0)))
}

/* the number of ties each node receives; in an undirected network the same as nwapi_outdegree() */
real colvector nwapi_indegree(| string scalar name)
{
	pointer(class `NWdef' scalar) scalar q
	string scalar s

	s = (args() == 0 ? "" : name)
	q = _nwapi_net(s)
	if (q->get_nodes() == 0) return(J(0, 1, .))
	return(vec(q->get_indegree(0)))
}

/* the node number of a label; stops with 485 when no node has the label (the first one when several have it) */
real scalar nwapi_nodeid(string scalar name, string scalar label)
{
	pointer(class `NWdef' scalar) scalar q
	real scalar i

	q = _nwapi_net(name)
	i = first_index_match(vec(q->nodes), label)
	if (i == 0) {
		errprintf("node %s not found in network %s\n", label, q->get_name())
		exit(`errNodeNotFound')
	}
	return(i)
}

/* a node given as a number or as a label becomes a node number, with the checks of the API; internal */
real scalar _nwapi_node(pointer(class `NWdef' scalar) scalar q, transmorphic node)
{
	real scalar i, n

	if (rows(node) != 1 | cols(node) != 1) {
		errprintf("the node must be a single node number or a single label\n")
		exit(198)
	}
	n = q->get_nodes()
	if (eltype(node) == "string") {
		i = first_index_match(vec(q->nodes), node)
		if (i == 0) {
			errprintf("node %s not found in network %s\n", node, q->get_name())
			exit(`errNodeNotFound')
		}
		return(i)
	}
	if (eltype(node) != "real") {
		errprintf("the node must be a node number (real) or a label (string)\n")
		exit(198)
	}
	if (node >= . | node != trunc(node)) {
		errprintf("the node number must be a whole number, not %s\n", strofreal(node))
		exit(198)
	}
	if (node < 1 | node > n) {
		errprintf("node %g does not exist in network %s (it has %g nodes)\n", node, q->get_name(), n)
		exit(`errNodeNotFound')
	}
	return(node)
}

/* the nodes a node sends ties to (all its neighbors in an undirected network), ascending node numbers, a column vector (0 x 1 if none) */
real colvector nwapi_neighbors(string scalar name, transmorphic matrix node)
{
	pointer(class `NWdef' scalar) scalar q
	real scalar i

	q = _nwapi_net(name)
	i = _nwapi_node(q, node)
	return(vec(q->neighbors(i)))
}

/* the nodes a node receives ties from (the same as nwapi_neighbors() in an undirected network), ascending, a column vector (0 x 1 if none) */
real colvector nwapi_inneighbors(string scalar name, transmorphic matrix node)
{
	pointer(class `NWdef' scalar) scalar q
	real scalar i

	q = _nwapi_net(name)
	i = _nwapi_node(q, node)
	return(vec(q->neighbors_in(i)))
}

end
