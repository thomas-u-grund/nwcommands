* Builds data/usair_full_bts.nwdta and data/usair_bts.nwdta from two tables of the US Bureau of Transportation
* Statistics (BTS), downloaded from TranStats (https://www.transtats.bts.gov/):
*   1. "T-100 Domestic Segment (U.S. Carriers)", year 2025, all months, all geography, with the fields
*      DepPerformed, Passengers, Distance, UniqueCarrier, UniqueCarrierName, Origin..., Dest..., AircraftType,
*      Year, Month, Class  (file T_T100D_SEGMENT_US_CARRIER_ONLY.csv; downloaded 30 November 2026)
*   2. "Master Coordinate" of the Aviation Support Tables (file T_MASTER_CORD.csv; downloaded 30 November 2026)
* Unpack both into one folder and run, from the repository root with Stata 17 and this copy of nwcommands first on
* the adopath:
*   do tools/build_usair.do "path/to/that/folder"
*
* What is kept (also in NOTICE.md and help netexample):
*   - scheduled passenger service (service class F) with at least one departure performed and at least one passenger;
*     flights from an airport to itself are left out;
*   - the months and carriers are added up for each one-way route (origin, destination);
*   - a route is a tie when at least 52 departures were performed on it in 2025;
*   - airports are identified by the BTS airport ID; the node name is the airport code of the 2025 route table;
*   - name, city, state and position of an airport come from the Master Coordinate record valid on 31 December 2025;
*   - usair_full holds every airport with at least one tie: the binary network usair_full and two valued networks,
*     usair_full_passengers and usair_full_departures;
*   - usair holds the 50 airports with direct ties to the most other airports (either direction; ties in this number
*     are broken by the passengers of the airport's routes) and the binary ties among them; the variable degree is
*     that number in the full network.
version 17
args src
if `"`src'"' == "" {
    display as error "give the folder with the two source files: do tools/build_usair.do folder"
    exit 198
}
clear all
nwclear

* ---- routes ----
import delimited using `"`src'/T_T100D_SEGMENT_US_CARRIER_ONLY.csv"', clear varnames(1) case(lower) ///
    stringcols(_all)
destring departures_performed passengers year origin_airport_id dest_airport_id, replace
assert year == 2025
keep if class == "F" & departures_performed > 0 & passengers > 0 & !missing(departures_performed, passengers)
drop if origin_airport_id == dest_airport_id
tempfile segments codes routes airports
save `segments'

* one airport code per airport ID
use `segments', clear
keep origin_airport_id origin
rename (origin_airport_id origin) (id iata)
save `codes'
use `segments', clear
keep dest_airport_id dest
rename (dest_airport_id dest) (id iata)
append using `codes'
duplicates drop
isid id
isid iata
save `codes', replace

use `segments', clear
collapse (sum) departures = departures_performed passengers, by(origin_airport_id dest_airport_id)
keep if departures >= 52
rename (origin_airport_id dest_airport_id) (from to)
save `routes'

* ---- airports: the coordinate record valid on 31 December 2025 ----
import delimited using `"`src'/T_MASTER_CORD.csv"', clear varnames(1) case(lower) stringcols(_all)
destring airport_id airport_seq_id latitude longitude, replace
generate start = date(substr(airport_start_date, 1, strpos(airport_start_date + " ", " ") - 1), "MDY")
generate thru = date(substr(airport_thru_date, 1, strpos(airport_thru_date + " ", " ") - 1), "MDY")
keep if start <= td(31dec2025) & (missing(thru) | thru >= td(31dec2025))
bysort airport_id (start airport_seq_id): keep if _n == _N
generate city = display_airport_city_name_full
generate state = airport_state_code
replace city = substr(city, 1, strrpos(city, ",") - 1) if strrpos(city, ",") > 0
rename (airport_id display_airport_name latitude longitude) (id name lat lon)
keep id name city state lat lon
save `airports'

* the airports that have a tie
use `routes', clear
keep from
rename from id
tempfile ends
save `ends'
use `routes', clear
keep to
rename to id
append using `ends'
duplicates drop
merge 1:1 id using `codes', keep(match master) assert(match using) nogenerate
merge 1:1 id using `airports', keep(match master) assert(match using) nogenerate
assert name != "" & city != "" & !missing(lat, lon)
sort iata
generate long node = _n
local N = _N
save `ends', replace

* ---- the three networks of usair_full, as matrices in the order of the airport codes ----
use `routes', clear
rename from id
merge m:1 id using `ends', keepusing(node) keep(match) assert(match using) nogenerate
rename (id node) (from i)
rename to id
merge m:1 id using `ends', keepusing(node) keep(match) assert(match using) nogenerate
rename (id node) (to j)
mata:
    N = strtoreal(st_local("N"))
    E = st_data(., ("i", "j", "departures", "passengers"))
    D = J(N, N, 0)
    P = J(N, N, 0)
    for (e = 1; e <= rows(E); e++) {
        D[E[e, 1], E[e, 2]] = E[e, 3]
        P[E[e, 1], E[e, 2]] = E[e, 4]
    }
    A = (D :> 0)
end
use `ends', clear
mata: codes = st_sdata(., "iata")'
mata: st_matrix("nb", rowsum((A + A') :> 0)); st_matrix("od", rowsum(A)); st_matrix("id", colsum(A)')
mata: st_matrix("pax", rowsum(P) + colsum(P)')
generate neighbors = nb[_n, 1]
generate passengers = pax[_n, 1]
generate long _outdegree = od[_n, 1]
generate long _indegree = id[_n, 1]
generate long _degree = _outdegree + _indegree
tempfile full
save `full'

clear
quietly nwset, mat(P) nodenames(codes) directed name(usair_full_passengers) nooutput
quietly nwset, mat(D) nodenames(codes) directed name(usair_full_departures) nooutput
quietly nwset, mat(A) nodenames(codes) directed name(usair_full) nooutput
nwload usair_full
keep _nwnode
generate iata = _nwnode
merge 1:1 iata using `full', keepusing(name city state lat lon _outdegree _indegree _degree) assert(match) nogenerate
sort _nwnode
order _nwnode iata name city state lat lon _outdegree _indegree _degree
label variable iata "airport code (BTS, 2025)"
label variable name "airport name"
label variable city "city"
label variable state "state or territory (postal code)"
label variable lat "latitude, degrees"
label variable lon "longitude, degrees (negative: west)"
label variable _outdegree "outgoing routes"
label variable _indegree "incoming routes"
label variable _degree "outgoing plus incoming routes"
label data "US domestic scheduled passenger routes 2025, 52+ departures (BTS T-100)"
nwsave "data/usair_full_bts", replace

* ---- usair: the 50 best connected airports ----
use `full', clear
gsort -neighbors -passengers iata
keep in 1/50
sort iata
mata: keep = st_data(., "node")
mata: S = A[keep, keep]; topcodes = st_sdata(., "iata")'
keep iata name city lat lon neighbors
rename (name city lat lon neighbors) (Name City Lat Lon degree)
tempfile top
save `top'
nwclear
clear
quietly nwset, mat(S) nodenames(topcodes) directed name(usair) nooutput
nwload usair
keep _nwnode
generate iata = _nwnode
merge 1:1 iata using `top', assert(match) nogenerate
drop iata
sort _nwnode
order _nwnode Name City Lat Lon degree
label variable Name "airport name"
label variable City "city"
label variable Lat "latitude, degrees"
label variable Lon "longitude, degrees (negative: west)"
label variable degree "airports with a direct route to or from it, in usair_full"
label data "The 50 best connected US airports 2025 (BTS T-100)"
nwsave "data/usair_bts", replace
display "usair build: ok"
