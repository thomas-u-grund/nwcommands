capture program drop nwegotie
program nwegotie, rclass
	version 12
	syntax [anything(name=netname)] , GENerate(string) [TIEs(string) OP(string) CUTOFF(real 0) DIAGonal VALues replace silent]

	// generate() is required (suite-wide style: a command whose whole purpose is producing variables has no default name)
	if "`generate'" == "" {
		di "{err}option {bf:generate()} required."
		exit 198
	}
	capture confirm name `generate'
	if _rc {
		di "{err}generate() must be a valid variable-name stub."
		exit 198
	}
	if "`op'" == "" local op "!="
	if !inlist("`op'", "!=", ">", ">=", "==", "<=", "<") {
		di "{err}op() must be one of !=, >, >=, ==, <= or <."
		exit 198
	}
	if "`values'" == "" {
		if "`ties'" == "" local ties "any"
		if !inlist("`ties'", "any", "both", "out", "in", "reciprocated", "equal") {
			di "{err}ties() must be any, both, out, in, reciprocated or equal."
			exit 198
		}
	}
	else {
		if "`ties'" == "" local ties "out"
		if !inlist("`ties'", "both", "out", "in", "reciprocated", "equal") {
			di "{err}With {bf:values}, ties() must be out, in, both, reciprocated or equal."
			exit 198
		}
	}
	local __diag = ("`diagonal'" != "")

	_nwsyntax `netname', max(9999)
	local __nets "`netname'"
	local __R : word count `__nets'
	if "`values'" != "" & `__R' > 1 {
		di "{err}Option {bf:values} describes the ties of one network; {bf:`__R'} networks were given."
		exit 198
	}

	// the networks have to describe the same nodes
	local __n0 .
	foreach nt in `__nets' {
		_nwsyntax `nt', max(1)
		if `__n0' == . local __n0 = `nodes'
		else if `nodes' != `__n0' {
			di "{err}The networks have different numbers of nodes (`__n0' and `nodes'); all networks of the list must describe the same nodes."
			exit 6056
		}
		_nwdenseguard, command(nwegotie) nodes(`nodes') copies(4)
	}
	local __nodes = `__n0'

	// the variables
	local __vars ""
	if "`values'" == "" {
		local __vars "`generate'_ties"
		foreach nt in `__nets' {
			local __vars "`__vars' `generate'_f_`nt' `generate'_p_`nt'"
		}
		local __vars "`__vars' `generate'_blau `generate'_iqv"
	}
	else {
		foreach s in n sum mean sd min max range {
			local __vars "`__vars' `generate'_`s'"
		}
	}
	foreach v in `__vars' {
		capture confirm name `v'
		if _rc | length("`v'") > 32 {
			di "{err}The variable name {bf:`v'} is not valid or is longer than 32 characters; use a shorter {bf:generate()} stub or shorter network names."
			exit 198
		}
		capture confirm variable `v', exact
		if _rc == 0 & "`replace'" == "" {
			di "{err}Variable {bf:`v'} already exists; specify {bf:replace}"
			exit 110
		}
	}

	local __nmiss 0
	foreach nt in `__nets' {
		_nwmissnote `nt', quiet
		local __nmiss = `__nmiss' + r(nmissing)
	}
	_nwsetobs `__nets'
	local __first : word 1 of `__nets'
	_nwsyncrows `__first'

	local __opcode = cond("`op'" == "!=", 1, cond("`op'" == ">", 2, cond("`op'" == ">=", 3, cond("`op'" == "==", 4, cond("`op'" == "<=", 5, 6)))))
	local __tiescode = cond("`ties'" == "any", 1, cond("`ties'" == "both", 2, cond("`ties'" == "out", 3, cond("`ties'" == "in", 4, cond("`ties'" == "reciprocated", 5, 6)))))

	foreach v in `__vars' {
		capture drop `v'
	}

	if "`values'" == "" {
		tempname __fs
		local k 0
		local __fvars ""
		foreach nt in `__nets' {
			local ++k
			_nwsyntax `nt', max(1)
			// each network keeps the rows of its own nodes: all networks of the list have the same nodes (checked above)
			qui gen double `generate'_f_`nt' = .
			mata: st_store((1::`nodes'), "`generate'_f_`nt'", nwx_tiecount(`netobj', `__tiescode', `__opcode', `cutoff', `__diag'))
			label variable `generate'_f_`nt' "Ties of ego in `nt' (ties(`ties'))"
			local __fvars "`__fvars' `generate'_f_`nt'"
		}
		qui egen double `generate'_ties = rowtotal(`__fvars') if _n <= `__nodes'
		label variable `generate'_ties "Ties of ego over the networks (ties(`ties'))"
		local __psq ""
		foreach nt in `__nets' {
			qui gen double `generate'_p_`nt' = `generate'_f_`nt' / `generate'_ties if `generate'_ties > 0 & _n <= `__nodes'
			label variable `generate'_p_`nt' "Share of ego's ties in `nt'"
			local __psq "`__psq' + `generate'_p_`nt'^2"
		}
		qui gen double `generate'_blau = 1 - (0 `__psq') if `generate'_ties > 0 & _n <= `__nodes'
		label variable `generate'_blau "Blau index of the mix of ego's ties over the networks"
		qui gen double `generate'_iqv = .
		if `__R' > 1 {
			qui replace `generate'_iqv = `generate'_blau / (1 - 1 / `__R') if _n <= `__nodes'
		}
		label variable `generate'_iqv "Blau index divided by its maximum 1 - 1/R"
		// restore the order of the variables: ties, then f and p of every network, then blau and iqv
		order `__vars'
	}
	else {
		local nt : word 1 of `__nets'
		_nwsyntax `nt', max(1)
		foreach s in n sum mean sd min max range {
			qui gen double `generate'_`s' = .
		}
		tempname __nw_tv
		mata: `__nw_tv' = nwx_tievalues(`netobj', `__tiescode', `__opcode', `cutoff', `__diag')
		mata: st_store((1::`nodes'), tokens("`__vars'"), `__nw_tv')
		mata: mata drop `__nw_tv'
		label variable `generate'_n "Number of ego's ties (ties(`ties'))"
		label variable `generate'_sum "Sum of the values of ego's ties"
		label variable `generate'_mean "Mean of the values of ego's ties"
		label variable `generate'_sd "Standard deviation of the values of ego's ties (divisor n)"
		label variable `generate'_min "Smallest value of ego's ties"
		label variable `generate'_max "Largest value of ego's ties"
		label variable `generate'_range "Range of the values of ego's ties"
	}

	return scalar N = `__nodes'
	return scalar R = `__R'
	return local networks "`__nets'"
	return local generate "`generate'"
	return local ties "`ties'"
	return local variables "`__vars'"

	if "`silent'" == "" {
		di "{hline 40}"
		di "{txt}  Network name(s): {res}`__nets'"
		di "{hline 40}"
		if "`values'" == "" {
			di "{txt}    Egonet tie composition"
		}
		else {
			di "{txt}    Egonet valued tie composition"
		}
		di "{txt}{p 3 3 2}(ties counted: {res}`ties'{txt}; a tie is a value that is not 0 and satisfies {res}x `op' `cutoff'{txt}; " cond(`__diag', "ties to self included", "ties to self left out") "){p_end}"
		if "`values'" == "" & `__R' == 1 {
			di "{txt}{p 3 3 2}(one network: the number of ties is the degree, every share is 1 and the Blau index is 0){p_end}"
		}
		if `__nmiss' > 0 {
			di "{txt}{p 3 3 2}(`__nmiss' missing ties are not ties){p_end}"
		}
		summarize `__vars'
	}
end

capture mata: mata drop nwx_tiemat()
capture mata: mata drop nwx_tiecount()
capture mata: mata drop nwx_tievalues()
mata:
// The tie matrix of a network: the value is a tie when it is not 0 (a zero is never a tie, whatever the operator),
// not missing, and x op cutoff holds. opc: 1 !=, 2 >, 3 >=, 4 ==, 5 <=, 6 <.
real matrix nwx_tiemat(real matrix X, real scalar opc, real scalar cutoff)
{
	real matrix T

	if (opc == 1) T = abs(X :- cutoff) :>= 1e-6
	else if (opc == 2) T = X :> cutoff
	else if (opc == 3) T = X :>= cutoff
	else if (opc == 4) T = abs(X :- cutoff) :< 1e-6
	else if (opc == 5) T = X :<= cutoff
	else T = X :< cutoff
	return(T :& (X :< .) :& (X :!= 0))
}

// Number of ties of every ego in one network. tc: 1 any (a tie in either direction, once), 2 both (in and out
// counted apart), 3 out, 4 in, 5 reciprocated, 6 equal (reciprocated with the same value both ways).
real colvector nwx_tiecount(pointer(class nw_def scalar) scalar p, real scalar tc, real scalar opc,
	real scalar cutoff, real scalar diag)
{
	real matrix X, T, Tt, K, S
	real scalar n

	X = *(p->get_matrix())
	n = rows(X)
	T = nwx_tiemat(X, opc, cutoff)
	Tt = T'
	K = J(n, n, 1)
	if (!diag) _diag(K, 0)
	if (tc == 1) S = T :| Tt
	else if (tc == 2) S = T + Tt
	else if (tc == 3) S = T
	else if (tc == 4) S = Tt
	else if (tc == 5) S = T :& Tt
	else S = T :& Tt :& (abs(X - X') :< 1e-6)
	return(rowsum(S :* K))
}

// Count, sum, mean, standard deviation (divisor n), minimum, maximum and range of the values of the ties of every ego
// (n x 7). tc: 2 both, 3 out, 4 in, 5 reciprocated, 6 equal. An ego without ties has a count of 0 and missing for the rest.
real matrix nwx_tievalues(pointer(class nw_def scalar) scalar p, real scalar tc, real scalar opc, real scalar cutoff,
	real scalar diag)
{
	real matrix X, T, res
	real rowvector oth, outok, inok, xo, xi, ok
	real colvector v
	real scalar n, i, k, mu

	X = *(p->get_matrix())
	n = rows(X)
	T = nwx_tiemat(X, opc, cutoff)
	res = J(n, 7, .)
	for (i = 1; i <= n; i++) {
		oth = J(1, n, 1)
		if (!diag) oth[i] = 0
		outok = T[i, .] :& oth
		inok = T[., i]' :& oth
		xo = X[i, .]
		xi = X[., i]'
		if (tc == 3) v = select(xo, outok)'
		else if (tc == 4) v = select(xi, inok)'
		else if (tc == 2) v = (select(xo, outok), select(xi, inok))'
		else {
			if (tc == 5) ok = outok :& inok
			else ok = outok :& inok :& (abs(xo - xi) :< 1e-6)
			v = (select(xo, ok), select(xi, ok))'
		}
		k = rows(v)
		if (k == 0) {
			res[i, 1] = 0
			continue
		}
		mu = sum(v) / k
		res[i, .] = (k, sum(v), mu, sqrt(sum((v :- mu) :^ 2) / k), min(v), max(v), max(v) - min(v))
	}
	return(res)
}
end
