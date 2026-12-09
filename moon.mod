// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "Duy-Engine/specbit"

version = "0.3.0"

readme = "README.mbt.md"

repository = "https://github.com/Duy-Engine/specbit"

license = "Apache-2.0"

keywords = [ "spec", "testing", "conformance", "gate", "developer-tools" ]

preferred_target = "native"

description = "Experimental spec/evidence checker for MoonBit: statement hashes, evidence links, lifecycle states, and optional test execution."

import {
  "moonbitlang/x@0.5.10",
}
