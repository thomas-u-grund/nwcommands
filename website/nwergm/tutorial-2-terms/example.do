* nwergm tutorial 2: terms and model specification
* Requires the core nwcommands and the package nwergm.

nwergm version

* ---- dyad-independent terms: co-offending in a London youth gang
nwwebuse gang, nwclear
describe
tabulate Birthplace
tabulate Prison

nwergm gang, structural(edges)
nwergm gang, structural(edges nodematch(Birthplace))
nwergm gang, structural(edges nodematch(Birthplace Residence Prison))
nwergm gang, structural(edges nodematchdiff(Birthplace))
nwergm gang, structural(edges nodematch(Birthplace) nodefactor(Birthplace) nodemix(Prison))

* ---- dyad-dependent terms: the Lazega lawyers' friendship network (directed)
nwwebuse lazega, nwclear
encode practice, generate(prac)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) seed(1)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(1) seed(1)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) gwidegree(0.5) seed(1)

* ---- the same model, the terms of the first part in structural(), the others as options: the fit is the same
nwergm lazega_fr, edges mutual structural(nodematch(prac) nodeicov(seniority) gwesp(decay=0.5 fixed)) seed(1)
