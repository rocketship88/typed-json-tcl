# Run every test file, each in its own tclsh (the dict and list parsers share the
# ::typed_json namespace, so they cannot be loaded into the same interpreter).
# Usage: tclsh run_tests.tcl
# Note: the tests print their results for inspection; this runner only reports
# whether each file ran to completion without an uncaught Tcl error.
set here [file dirname [file normalize [info script]]]
set failed 0
foreach t {test_dict.tcl test_list.tcl test_util_set.tcl test_util_insert.tcl} {
    puts -nonewline [format "%-24s " $t]
    if {[catch {exec [info nameofexecutable] [file join $here $t]} out]} {
        puts "FAILED"
        puts $out
        incr failed
    } else {
        puts "ran OK ([llength [split $out \n]] lines of output)"
    }
}
exit [expr {$failed ? 1 : 0}]
