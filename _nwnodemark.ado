*! Marks the variables that exist before a node command runs, so that _nwnodestats can tell which ones it created.
capture program drop _nwnodemark
program _nwnodemark
	args top
	// a node command that calls another one: only the outermost call reports
	if "$NW_NODERUN" != "" exit
	global NW_NODERUN 1
	global NW_ROWNOTE
	mata: _nwnodemark()
	c_local `top' 1
end

capture mata: mata drop _nwnodemark()
mata:
void _nwnodemark()
{
	real scalar i

	for (i = 1; i <= st_nvar(); i++) st_global(st_varname(i) + "[nwnodeold]", "1")
}
end
