* nwergm tutorial 2: terms and model specification
* Requires the core nwcommands and the package nwergm.

nwergm version

* ---- dyad-independent terms: co-offending in a London youth gang
nwwebuse gang, nwclear
describe
tabulate Birthplace
tabulate Prison

nwergm gang, edges
nwergm gang, edges nodematch(Birthplace)
nwergm gang, edges nodematch(Birthplace Residence Prison)
nwergm gang, edges nodematchdiff(Birthplace)
nwergm gang, edges nodematch(Birthplace) nodefactor(Birthplace) nodemix(Prison)

* ---- dyad-dependent terms: the Lazega lawyers' friendship network (directed)
nwwebuse lazega, nwclear
encode practice, generate(prac)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) seed(1)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(1) seed(1)
nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) gwidegree(0.5) seed(1)

* ---- several variables at once: terms given more than once, each with its own arguments, and two decays in one gwesp
encode gender, generate(gend)
set linesize 100
nwergm lazega_fr, edges mutual nodematch(gend, diff) nodematch(prac) nodecov(age) nodecov(seniority) gwesp(0.3 0.8) seed(1)
