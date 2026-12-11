* nwsaom tutorial 13: combining several groups with a meta-analysis
* Requires the core nwcommands and the package nwsaom.

* The example data set baerveldt19 holds 19 school classes from the Dutch
* Social Behavior study, each observed twice. We use the first four.
nwwebuse baerveldt19, nwclear

* Class 1: describe the networks of the two waves, fit the model and store
* the result.
nwsaom describe, waves(school1_w1 school1_w2)
nwsaom, waves(school1_w1 school1_w2) outdegree reciprocity transtrip seed(5)
estimates store school1

* Classes 2 to 4: the same, without the output (class 2 is described,
* because it has the lowest Jaccard index)
nwsaom describe, waves(school2_w1 school2_w2)
quietly nwsaom, waves(school2_w1 school2_w2) outdegree reciprocity transtrip seed(5)
estimates store school2

quietly nwsaom, waves(school3_w1 school3_w2) outdegree reciprocity transtrip seed(5)
estimates store school3

quietly nwsaom, waves(school4_w1 school4_w2) outdegree reciprocity transtrip seed(5)
estimates store school4

* Combine: the mean effect, the between-class standard deviation,
* and a test of whether the classes differ
nwsaom meta school1 school2 school3 school4

* The numbers are kept in r()
nwsaom meta school1 school2 school3 school4, notable
matrix list r(theta), format(%7.3f)
matrix list r(se), format(%7.3f)
