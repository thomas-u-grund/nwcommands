set linesize 90
set scheme s1network
nwknotly using class.nwdraw, nwclear
nwds
nwsummarize knotly_advice
ds
nwdegree knotly_advice, generate(named chosen)
gsort -chosen
list _nwnode gender chosen in 1/6, noobs
nwplot knotly_advice, color(gender) size(chosen) label(_nwnode)
