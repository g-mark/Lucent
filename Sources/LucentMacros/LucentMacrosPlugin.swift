import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct LucentMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        InputMarkerMacro.self,
        InputsMacro.self,
        ViewActionsMacro.self,
        ViewStateMacro.self,
        ViewFacingMarkerMacro.self
    ]
}
