* nwsaom tutorial 13: combining several groups with a meta-analysis
* Requires the core nwcommands and the package nwsaom.
* The eight csv files (school1_wave1.csv ... school4_wave2.csv) must be in
* the current folder; they are on the website next to this tutorial.

* Four school classes, each observed twice (one csv file per wave).
* Class 1: read the two adjacency matrices as networks, describe them,
* fit the model and store the result.
nwclear
quietly nwimport school1_wave1.csv, type(matrix) nwappend name(school1_w1)
quietly nwimport school1_wave2.csv, type(matrix) nwappend name(school1_w2)
nwsaom describe, waves(school1_w1 school1_w2)
nwsaom, waves(school1_w1 school1_w2) outdegree reciprocity transtrip seed(5)
estimates store school1

* Classes 2 to 4: the same, without the output (class 2 is described,
* because it has the lowest Jaccard index)
quietly nwimport school2_wave1.csv, type(matrix) nwappend name(school2_w1)
quietly nwimport school2_wave2.csv, type(matrix) nwappend name(school2_w2)
nwsaom describe, waves(school2_w1 school2_w2)
quietly nwsaom, waves(school2_w1 school2_w2) outdegree reciprocity transtrip seed(5)
estimates store school2

quietly nwimport school3_wave1.csv, type(matrix) nwappend name(school3_w1)
quietly nwimport school3_wave2.csv, type(matrix) nwappend name(school3_w2)
quietly nwsaom, waves(school3_w1 school3_w2) outdegree reciprocity transtrip seed(5)
estimates store school3

quietly nwimport school4_wave1.csv, type(matrix) nwappend name(school4_w1)
quietly nwimport school4_wave2.csv, type(matrix) nwappend name(school4_w2)
quietly nwsaom, waves(school4_w1 school4_w2) outdegree reciprocity transtrip seed(5)
estimates store school4

* Combine: the mean effect, the between-class standard deviation,
* and a test of whether the classes differ
nwsaom meta school1 school2 school3 school4

* The numbers are kept in r()
nwsaom meta school1 school2 school3 school4, notable
matrix list r(theta), format(%7.3f)
matrix list r(se), format(%7.3f)
