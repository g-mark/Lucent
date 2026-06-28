@attached(peer, names: named(Input), named(inputToAction))
public macro Inputs() = #externalMacro(
    module: "LucentMacros",
    type: "InputsMacro"
)

@attached(peer)
public macro Input() = #externalMacro(
    module: "LucentMacros",
    type: "InputMarkerMacro"
)
