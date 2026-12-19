# Tests for typed_json::dict (run with: tclsh test_dict.tcl)

# Locate the modules directory relative to this file and add it to the module path
set ::__here [file dirname [file normalize [info script]]]
::tcl::tm::path add [file join $::__here modules]
unset ::__here
package require typed_json::dict

# =============================================================================
# Test with various JSON types
# =============================================================================
set ::___lg___ [linsert [info global] end ___lg___] ;# skip initial system set of globals, + this one
catch {console show}
#Test JSON that shows all type distinctions
set testJson {{
        "stringproperty": "abc",
        "stringnumber": "123",
        "integernumber": 123,
        "floatnumber": 123.45,
        "scientificnumber": 1.23e-4,
        "objectproperty": {"one": 1, "two": "2"},
        "array": ["foo", 2, "2", null, true, false, {"nested": "object"}, [1,"nested","array"]],
        "null": null,
        "true": true,
        "false": false
    }}

puts "=== tDOM-style JSON Parser with Value-Based Typing ==="
puts ""

set result [typed_json::json2dict $testJson]
puts "1. Full typed structure:"
puts $result
puts ""

#Extract the OBJECT data from the result
lassign $result rootType rootData
if {$rootType eq "OBJECT"} {
    puts "2. Demonstrating type distinctions:"
    
    # String vs Number
    set stringnum [dict get $rootData "stringnumber"]
    set intnum [dict get $rootData "integernumber"]
    puts "   \"123\" (string): [typed_json::getType $stringnum] = [typed_json::getValue $stringnum]"
    puts "   123 (number):    [typed_json::getType $intnum] = [typed_json::getValue $intnum]"
    
    # Different number types
    set floatnum [dict get $rootData "floatnumber"]
    set scinotnum [dict get $rootData "scientificnumber"]
    puts "   123.45:     [typed_json::getType $floatnum] = [typed_json::getValue $floatnum]"
    puts "   1.23e-4:    [typed_json::getType $scinotnum] = [typed_json::getValue $scinotnum]"
    
    # Boolean and null
    set nullval [dict get $rootData "null"]
    set trueval [dict get $rootData "true"]
    puts "   null:       [typed_json::getType $nullval]"
    puts "   true:       [typed_json::getType $trueval]"
    
    puts ""
    puts "3. Working with arrays (no keys needed!):"
    set arrayData [dict get $rootData "array"]
    lassign $arrayData arrayType arrayContents
    puts "   Array type: $arrayType"
    puts "   Array contents:"
    
    set i 0
    foreach item $arrayContents {
        puts "     \[$i\]: [typed_json::getType $item] = [typed_json::getValue $item]"
        incr i
    }
}

puts ""
puts "4. Root-level array example:"
set rootArrayJson {["apple", 42, "42", true, null, {"key": "value"}]}
set arrayResult [typed_json::json2dict $rootArrayJson]
lassign $arrayResult rootType rootContents
puts "   Root type: $rootType"
puts "   Contents:"
set i 0
foreach item $rootContents {
    puts "     \[$i\]: [typed_json::getType $item] = [typed_json::getValue $item]"
    incr i
}

puts ""
puts "5. Testing with options:"
set debugResult [typed_json::json2dict {{"key": "value"}} -debug no -root "wrapper"]
puts "   With -debug no -root \"wrapper\":"
puts "   Result: $debugResult"

set testJson2 {{
        "stringproperty": "abc",
        "objectproperty": {"one": 1, "two": "two"},
        "array": ["foo", -2.23, null, true, false, {"one": 1, "two": "two"}, [2,16,24]],
        "number": 2022,
        "null": null,
        "true": true,
        "false":  false
    }}

set result2 "error"
if [catch {
    set result2 [typed_json::json2dict $testJson2 -debug no]
} err_code] {
    puts stderr $err_code
}
puts "\n6. Full typed structure for usenet example:"
puts $result2
puts ""

puts "7. Utility function examples:"
set sampleData ""
set surrogateMode [expr {[package vcompare [info patchlevel] 9.0] >= 0 ? "" : "attempt"}]
if [catch {
    set sampleData [typed_json::json2dict {{
            "user": {
                "name": "Alice \uD83D\uDE00\uD83D\uDE0E  \nwith newline\u2022 <- unicode \" imbedded quote\\  ",
                "age": 30,
                "contacts": {
                    "email": "alice@example.com",
                    "phone": "555-1234"
                }
            },
            "products": [
            {"name": "Widget", "price": 19.99},
            {"name": "Gadget", "price": 29.99}
        ],
            "settings": {
                "debug": true,
                "timeout": 5000
            }
        }} -surrogate $surrogateMode]
} err_code] {
    puts "Error: $err_code "
}

if [catch {
    # Find all occurrences of "name" key
    puts "   Finding all 'name' keys:"
    set nameResults [typed_json::findKey $sampleData "name"]
    foreach result $nameResults {
        lassign $result status key typedValue
        puts "     Found: $key = [typed_json::getValue $typedValue] (type: [typed_json::getType $typedValue])"
    }
    
#   Navigate to specific path
    puts "   Path navigation:"
    set emailValue [typed_json::getPath $sampleData "user.contacts.email"]
    puts "     user.contacts.email = [typed_json::getValue $emailValue]"
    
#   Find all strings
    puts "   All STRING values:"
    set allStrings [typed_json::findByType $sampleData "STRING"]
    foreach str $allStrings {
        puts "     \"[typed_json::getValue $str]\""
    }
    
#   Get all keys
    puts "   All keys in structure:"
    set allKeys [typed_json::getAllKeys $sampleData]
    foreach key $allKeys {
        puts "     $key"
    }
    
#   Convert back to plain Tcl
    puts "\n-----    Convert to plain Tcl (type info lost):"
    set plainTcl [typed_json::asPlainTcl $sampleData]
    puts "     $plainTcl"
    
#   Convert to XML
    puts "\n-----   Convert to XML (ASCII mode):"
    set xmlOutput [typed_json::asXml $sampleData "" yes]
    puts $xmlOutput
    
#   Convert back to JSON
    puts "\n-----   Convert back to JSON (ASCII mode):"
    set jsonOutput [typed_json::asJson $sampleData "" yes]
    puts $jsonOutput
    
    
    puts "\n-----   Round-trip test: JSON -> typed -> JSON -> typed"
    set sampleData2 [typed_json::json2dict $jsonOutput]
    if {$sampleData2 != $sampleData} {
        puts "FAILED: Structures don't match!"
        puts "$sampleData2\n != \n$sampleData"
    } else {
        puts "PASSED: Round-trip successful - structures match exactly"
    }
} err_code] {
    puts "Error: $err_code"
}


#Just for this test file
namespace import typed_json::convertEscapes

#Now you can call it directly
#set output [convertEscapes $input]

#Test cases
if [catch {
    
    puts "\n\nTesting Unicode escape conversion with surrogate pairs\n"
    
#   Test 1: Basic escapes
    puts "Test 1: Basic escapes"
    set input "Hello\\nWorld\\t\\\""
    set output [convertEscapes $input]
    puts "Input:  $input"
    puts "Output: $output"
    puts ""
    
#   Test 2: BMP Unicode (simple \uXXXX)
    puts "Test 2: BMP Unicode"
    set input "Bullet\\u2022"
    set output [convertEscapes $input]
    puts "Input:  $input"
    puts "Output: $output"
    puts ""
    
#   Test 3: Emoji via surrogate pair
    puts "Test 3: Emoji (surrogate pair)"
    set input "Grinning\\uD83D\\uDE00face"
    set output [convertEscapes $input]
    puts "Input:  $input"
    puts "Output: $output"
    puts ""
    
#   Test 4: Multiple emojis
    puts "Test 4: Multiple emojis"
    set input "\\uD83D\\uDE00\\uD83D\\uDE0E"
    set output [convertEscapes $input]
    puts "Input:  $input"
    puts "Output: $output"
    puts ""
    
#   Test 5: Mixed content
    puts "Test 5: Mixed BMP and surrogate pairs"
    set input "Star\\u2B50and\\uD83C\\uDF1Fsparkle"
    set output [convertEscapes $input]
    puts "Input:  $input"
    puts "Output: $output"
    puts ""
    
#   Error tests
    puts "Error tests:"
    
#   Test 6: Orphaned high surrogate
    puts "\nTest 6: Orphaned high surrogate (should error)"
    if {[catch {convertEscapes "\\uD83Dno-low"} err]} {
        puts "Error (expected): $err"
    }
    
#   Test 7: Orphaned low surrogate
    puts "\nTest 7: Orphaned low surrogate (should error)"
    if {[catch {convertEscapes "\\uDE00orphaned"} err]} {
        puts "Error (expected): $err"
    }
    
#   Test 8: Invalid surrogate pair
    puts "\nTest 8: Invalid surrogate pair (should error)"
    if {[catch {convertEscapes "\\uD83D\\u0041"} err]} {
        puts "Error (expected): $err"
    }
    
    puts "\nAll tests complete!"
    
} err_code details] {
    puts "error: $err_code\n\n $details"
}
#set ::___lg___ ""
#Extra lines for easy copy/paste
proc lg {{pat **} {delimiter |} {max 80}} {          # list globals
    set a [lsort -dictionary [info global ${pat}*]]
    foreach gvar $a {
        if { $gvar in $::___lg___  && $pat eq "**"} {
            continue
        }
        if {[array exists ::$gvar]} { ;# it is an array get some indices
            set val "() [lsort -dictionary [array names ::$gvar]]"
        } elseif { [info exists ::${gvar}] } {
            set val ${delimiter}[set ::${gvar}]$delimiter
            regsub -all {\n} $val [apply {code {eval set str "\\u[string map "U+ {}" $code]"}} 2936] val ;# or 21B2
        } else {
            continue ;# skip if we cant get the value
        }
        catch {
            puts [format "--- %-20s = %s" $gvar [string range $val 0 $max]]
        }
    }
}

# =============================================================================
# Object keys containing characters that need escaping must survive asJson/asXml
# =============================================================================
puts "\n\nTesting escaping of object keys in asJson / asXml\n"
set keyJson {{"k\"ey": 1, "a\\b": 2, "t\tab": 3, "nl\nx": 4, "<&>": {"in\"ner": [1]}}}
set keyData [typed_json::json2dict $keyJson]
foreach {label ascii} {"asJson" no "asJson (ASCII mode)" yes} {
    if {[catch {typed_json::json2dict [typed_json::asJson $keyData "" $ascii]} reparsed]} {
        puts "FAILED: $label output is not valid JSON: $reparsed"
    } elseif {$reparsed ne $keyData} {
        puts "FAILED: $label round trip changed the structure"
    } else {
        puts "PASSED: $label key escaping round trip"
    }
}
set xmlOut [typed_json::asXml $keyData]
if {[string first "key=\"k\"ey\"" $xmlOut] >= 0 || [string first "key=\"<&>\"" $xmlOut] >= 0} {
    puts "FAILED: asXml left special characters unescaped in a key attribute"
} else {
    puts "PASSED: asXml key attribute escaping"
}
