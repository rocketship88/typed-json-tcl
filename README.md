# typed-json - Pure Tcl JSON Parser with Type Preservation

A pure Tcl JSON parser that preserves complete type information, similar to tDOM's `-json` option but without requiring binary extensions. Packaged as Tcl modules (`.tm` files), with two interchangeable parser implementations optimized for different use cases, plus an optional utility module.

For more information and examples, see the [typed-json wiki manual](https://wiki.tcl-lang.org/page/typed%2Djson) (linked under "See Also" at the bottom of this file). Wiki examples may still show the older approach of loading the code with `source`; with this layout, use `package require` as described below.

## What's New

- **The repository is now module based.** The parsers and utilities were reorganized from files that you `source` into standard Tcl modules (`.tm` files) that you load with `package require` (`typed_json::dict`, `typed_json::list` and `typed_json::util`).
- The tests that were embedded at the bottom of the parser files are now separate test files (`test_*.tcl`), and `run_tests.tcl` runs them all. See [Repository Layout](#repository-layout).
- The old `jsonparser.tcl`, `jsonparser-list.tcl`, `jsonutilities.tcl`, `test_utility1.tcl` and `test_utility2.tcl` files are gone. The parser and utility code and the tests are otherwise unchanged, apart from the fix below.
- The dict and list parsers cannot be loaded into the same interpreter, and the utility module requires the dict parser.
- **Bug fix:** `asJson` and `asXml` now escape object keys. Previously a key containing a quote, backslash or control character produced invalid JSON (or an invalid XML attribute). In ASCII mode non-ASCII keys are now escaped the same way as values.

## Features

- **Pure Tcl implementation** - no binary dependencies required
- **Type preservation** - maintains JSON type information for accurate round-trip conversion
- **Flask-based lexing** - demonstrates advanced Tcl parsing techniques
- **Comprehensive error handling** - clear error messages for invalid JSON
- **Unicode support** - handles escape sequences and surrogate pairs
- **Utility functions** - convenient methods for working with parsed data
- **JSON5 support** - optional comment parsing (single-line `//` and multi-line `/* */`)

## Two Implementations

### `typed_json::dict` (Dict-based) - `modules/typed_json/dict-1.0.tm`
- Uses Tcl's `dict` for objects - efficient O(1) key lookups
- "Last wins" behavior for duplicate keys (standard JSON parser behavior)
- Mixed dict/list operations (some shimmering between representations)
- **Best for**: General JSON processing, APIs, performance-critical applications

### `typed_json::list` (List-based) - `modules/typed_json/list-1.0.tm`
- Uses pure list operations throughout - eliminates representation shimmering
- Preserves duplicate keys in order (tDOM compatible)
- O(n) key lookups for objects
- **Best for**: tDOM compatibility, duplicate key preservation, maximum compatibility

**Only one parser can be loaded in an interpreter at a time.** Both define the `::typed_json` namespace and the same commands, so loading the second one raises an error. Pick the one that matches your needs.

## Repository Layout

```
modules/typed_json/dict-1.0.tm   dict-based parser      (package typed_json::dict)
modules/typed_json/list-1.0.tm   list-based parser      (package typed_json::list)
modules/typed_json/util-1.0.tm   path based set/insert utilities (package typed_json::util)
test_dict.tcl                    tests/demo for the dict parser
test_list.tcl                    tests/demo for the list parser
test_util_set.tcl                tests for setObjectByPath / setJsonObjectByPath
test_util_insert.tcl             tests for insertIntoArrayAtPath / insertJsonIntoArrayAtPath
run_tests.tcl                    runs all of the above, each in its own tclsh
```

The `.tm` files follow the standard Tcl module naming (`name-version.tm`, with `::` in the package name mapped to a directory), so they can be found with `::tcl::tm::path add`.

## Quick Start

### Running the Tests
Unzip everything into one directory, then run any test file with `tclsh`. Each test file uses `info script` to find the `modules` directory next to it, so it works from any current directory:
```bash
tclsh test_dict.tcl            # dict-based parser
tclsh test_list.tcl            # list-based parser
tclsh test_util_set.tcl        # utilities: set by path
tclsh test_util_insert.tcl     # utilities: insert into arrays
tclsh run_tests.tcl            # all of the above
```
The tests print their results for inspection; the cases that are expected to fail print `Error (expected): ...`. `run_tests.tcl` only checks that each file runs to completion without an uncaught error.

Why two utility test files? They cover two different groups of utility functions: `test_util_set.tcl` (modify values by path, with validation and error cases, plus a timing loop) and `test_util_insert.tcl` (insert into arrays at an index such as `0`, `end` or `end-1`, plus the JSON-text variants).

### Using as a Library
Add the directory that contains `modules` to the Tcl module path, then `package require`:
```tcl
# Directory where you unzipped the files (adjust as needed)
::tcl::tm::path add /path/to/modules
# or relative to your script:
# ::tcl::tm::path add [file join [file dirname [file normalize [info script]]] modules]

package require typed_json::dict      ;# or: package require typed_json::list

# Parse JSON with type information preserved
set data [typed_json::json2dict {{"name": "Alice", "age": 30}}]
puts $data
# Output: OBJECT {name {STRING Alice} age {NUMBER 30}}

# Extract values
puts [typed_json::getValue [typed_json::getPath $data "name"]]
# Output: Alice
```
You can also set the `TCL8_6_TM_PATH` (or `TCL9_0_TM_PATH`) environment variable instead of calling `tm::path add`, or copy the `modules` directory into one of the directories that `::tcl::tm::path list` shows.

## API Reference

### Main Function
```tcl
typed_json::json2dict jsonString ?options?
```

### Options
```
-convert yes|no         - Convert JSON escapes to Tcl strings (default: yes)
-strict yes|no          - Disable JSON5 comments, enforce RFC 7159 compliance (default: no)
-maxnesting integer     - Maximum nesting depth (default: 2000)
-root name              - Wrap result in root element (default: "")
-surrogate mode         - Handle Unicode surrogate pairs: attempt|error|ignore|replace
-debug yes|no           - Enable tokenizer debug output (default: no)
```

### Utility Functions
```tcl
typed_json::getValue typedData                    # Extract value from typed element
typed_json::getType typedData                     # Get type of element
typed_json::isType typedData type                 # Check if element matches type
typed_json::getPath data "key.subkey"             # Navigate using dot notation
typed_json::findKey data keyName                  # Find all occurrences of key
typed_json::findByType data "STRING"              # Find all values of specific type
typed_json::getAllKeys data                       # Get all key paths recursively
typed_json::asPlainTcl data                       # Convert to plain Tcl dict/list
typed_json::asJson data                           # Convert back to JSON format
typed_json::asXml data                            # Convert to XML format
```

## Type Representation

JSON values are represented as typed Tcl structures:

| JSON Type | Representation |
|-----------|----------------|
| `"hello"` | `{STRING hello}` |
| `123` | `{NUMBER 123}` |
| `123.45` | `{NUMBER 123.45}` |
| `true` | `TRUE` |
| `false` | `FALSE` |
| `null` | `NULL` |
| `{}` | `{OBJECT {...}}` |
| `[]` | `{ARRAY {...}}` |

## Usage Examples

### Basic Navigation
```tcl
set json {{"users": ["Alice", "Bob"], "count": 2}}
set data [typed_json::json2dict $json]

# Navigate to nested values
set users [typed_json::getValue [typed_json::getPath $data "users"]]
foreach user $users {
    puts [typed_json::getValue $user]
}
# Output: Alice
#         Bob
```

### Key Discovery
```tcl
set data [typed_json::json2dict {{"name": "Alice", "details": {"age": 30, "city": "NYC"}}}]

# Get all keys
set keys [typed_json::getAllKeys $data]
puts $keys
# Output: name details details.age details.city

# Find specific types
set strings [typed_json::findByType $data "STRING"] 
foreach str $strings {
    puts [typed_json::getValue $str]
}
# Output: Alice
#         NYC
```

### Duplicate Key Handling

**Dict-based version (`typed_json::dict`):**
```tcl
set result [typed_json::json2dict {{"a":"first", "a":"second"}}]
# Result: OBJECT {a {STRING second}}  # Last wins
```

**List-based version (`typed_json::list`):**
```tcl
set result [typed_json::json2dict {{"a":"first", "a":"second"}}] 
# Result: OBJECT {a {STRING first} a {STRING second}}  # Both preserved
```

### Unicode and Escapes
```tcl
# Basic escapes
set result [typed_json::convertEscapes "Hello\nWorld\t\"test\""]
# Result: Hello[newline]World[tab]"test"

# Unicode (including emoji with surrogate pairs in Tcl 9.0+)
set result [typed_json::json2dict {{"emoji": "Smile\uD83D\uDE00face"}}]
# Tcl 8.6 cannot represent characters above U+FFFF: this call raises an error there.
# Adding "-surrogate attempt" avoids the error, but the emoji is not preserved (it comes back as "?").
```
## JSON Utilities (Optional)

The `typed_json::util` module (`modules/typed_json/util-1.0.tm`) provides path-based manipulation functions that work with the **dict-based parser only**. It does `package require typed_json::dict` itself, so it cannot be combined with the list parser (loading it after `typed_json::list` raises an error). These utilities use dot notation for path navigation (e.g., "server.host.primary"). They also have lower level versions that use typed-json dicts/lists structures. The path versions simply parse the paths and then call the typed-json functions. These functions are specific to this implementation; tDOM has no equivalents.

### Key Functions
- **`setObjectByPath`** - Modify existing object values via path notation and typed-json dict (an empty new value deletes the key)
- **`setJsonObjectByPath`** - Same but using JSON text
- **`insertIntoArrayAtPath`** - Insert values into arrays at specific indices via path and typed-json dict 
- **`insertJsonIntoArrayAtPath`** - Same but using JSON text
- **`validateTypedJson`**, **`validateTclIndex`** - Helpers used by the above

All of these live in the `typed_json` namespace and are exported, so `namespace import typed_json::*` makes them available unqualified.

### Path Delimiter Configuration
The default path delimiter is `"."`. To change it to a different single character (single only - uses split to parse):
```tcl
set typed_json::delimiter "/"
# Now use paths like "server/host/primary"
```

### Example Usage
```tcl
# Load parser and utilities
package require typed_json::dict
package require typed_json::util

# Parse and modify JSON
set config [typed_json::json2dict $jsonString]
set newConfig [typed_json::setObjectByPath $config "server.host" {STRING "newhost"}]

# Use JSON text directly
set result [typed_json::setJsonObjectByPath $config "database.settings" {"timeout": 30}]

# Array manipulation
set updated [typed_json::insertIntoArrayAtPath $data "users" 0 {STRING "NewUser"}]
```
## Design Philosophy

This parser is intended for simple JSON processing where a pure Tcl solution is desirable, or for educational use demonstrating the flask lexing framework. It provides convenient utility functions for common operations and does not claim to be anywhere near as efficient as tDOM.

For applications requiring high-performance JSON processing, complex document manipulation, or handling of very large JSON datasets, consider using a tDOM binary solution.

**Key behaviors:**
- Dict version: "Last wins" for duplicate keys (consistent with most JSON parsers)
- List version: Preserves all duplicate keys in order (tDOM compatible)
- Type information preserved for accurate round-trip conversion  
- Utility functions designed for simple dict-style access patterns

## Requirements

- Tcl 8.6+ (Tcl 9.0+ recommended for full Unicode support). Tested with Tcl 8.6.14, 9.0.2 and 9.1.
- No external dependencies

## JSON Specification Compliance

Implements RFC 7159 with these behaviors:
- Duplicate object keys: Dict version uses "last wins", List version preserves all
- Comments: Supported by default (JSON5-style), disable with `-strict yes`
- Unicode: Full support including surrogate pairs for non-BMP characters
- Numbers: Supports integers, floats, and scientific notation
- Strings: Handles all standard JSON escape sequences

## Acknowledgements

This typed JSON implementation draws inspiration from the design principles established in tDOM's JSON parser by Rolf Ade and the tDOM development team. tDOM's approach to preserving JSON type information during parsing has been influential in the Tcl community for solving the fundamental challenge of round-trip JSON conversion in Tcl's string-oriented environment.

We thank Rolf Ade for his continued maintenance and development of tDOM, and for pioneering type-preserving JSON parsing patterns that benefit the entire Tcl ecosystem.

**tDOM project:** http://tdom.org  
**tDOM repository:** http://core.tcl.tk/tdom

## License

Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS.

## See Also

- [typed-json wiki manual](https://wiki.tcl-lang.org/page/typed%2Djson) - Complete documentation and examples
- [flask - A mini flex/lex procedure](https://wiki.tcl-lang.org/page/flask+a+mini%2Dflex%2Flex+proc) - The lexing framework used by this parser
- [tDOM](https://wiki.tcl-lang.org/page/tDOM) - High-performance XML/JSON processing with DOM interface
- [JSON](https://wiki.tcl-lang.org/page/JSON) - Other Tcl JSON parsing solutions
- 
