* Writes the files that cscripts/ref/xchg_check.R reads with igraph, rgexf and xucinet. Usage (from the core directory):
*   do cscripts/ref/xchg_export_for_r.do "<output directory>"
args outdir
clear mata
set more off
nwclear
nwset, mat((0,2,0,0,1.5,0,0\2,0,3,0,0,0,0\0,3,0,.25,0,0,0\0,0,.25,0,0,0,0\1.5,0,0,0,4,0,0\0,0,0,0,0,0,0\0,0,0,0,0,0,0)) name(und) undirected selfloop labs(A&B,x<y>,O'Neil,Ann Lee,Zoë,Isolde,Dee)
gen age = 20 + 5 * _n in 1/7
replace age = . in 3
gen str12 grp = "g" + string(mod(_n, 3)) in 1/7
replace grp = "a&b <c> 'q'" in 2
foreach t in graphml gexf vna dot {
	nwexport und, type(`t') fname("`outdir'/und") replace attributes(age grp)
}
nwset, mat((0,2,3,0\2,0,1,0\3,1,0,0\0,0,0,0)) name(rec) directed labs(a,b,c,d)
foreach t in graphml gexf vna dot {
	nwexport rec, type(`t') fname("`outdir'/rec") replace
}
nwset, mat((0,1,0,1\0,0,1,0\1,0,0,0\0,0,0,0)) name(bin) directed labs(a,b,c,d)
foreach t in graphml gexf vna dot {
	nwexport bin, type(`t') fname("`outdir'/bin") replace
}
