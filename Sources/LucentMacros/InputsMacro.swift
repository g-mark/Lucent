import SwiftSyntax
import SwiftSyntaxMacros

public struct InputsMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let enumDecl = declaration.as(EnumDeclSyntax.self) else {
            throw MacroExpansionErrorMessage("@Inputs can only be applied to an enum")
        }

        let inputCases = collectInputCases(from: enumDecl)
        return [
            generateInputEnum(cases: inputCases),
            generateInputToAction(enumName: enumDecl.name.text, cases: inputCases)
        ]
    }

    private struct CaseInfo {
        let name: String
        let parameters: [EnumCaseParameterSyntax]
    }

    private static func collectInputCases(from enumDecl: EnumDeclSyntax) -> [CaseInfo] {
        enumDecl.memberBlock.members.flatMap { member -> [CaseInfo] in
            guard let caseDecl = member.decl.as(EnumCaseDeclSyntax.self),
                  caseDecl.isMarkedAsInput
            else {
                return []
            }

            return caseDecl.elements.map { element in
                CaseInfo(
                    name: element.name.text,
                    parameters: element.parameterClause.map { Array($0.parameters) } ?? []
                )
            }
        }
    }

    private static func generateInputEnum(cases: [CaseInfo]) -> DeclSyntax {
        let caseLines = cases.map { info -> String in
            guard !info.parameters.isEmpty else {
                return "case \(info.name)"
            }

            let parameterList = info.parameters.map { parameter -> String in
                let type = parameter.type.trimmedDescription
                guard let label = parameter.firstName?.text, label != "_" else {
                    return type
                }
                return "\(label): \(type)"
            }.joined(separator: ", ")

            return "case \(info.name)(\(parameterList))"
        }.joined(separator: "\n    ")

        if caseLines.isEmpty {
            return "enum Input: Sendable { }"
        }

        return """
        enum Input: Sendable {
            \(raw: caseLines)
        }
        """
    }

    private static func generateInputToAction(enumName: String, cases: [CaseInfo]) -> DeclSyntax {
        let switchCases = cases.map { info -> String in
            guard !info.parameters.isEmpty else {
                return """
                case .\(info.name):
                            .\(info.name)
                """
            }

            let bindings = info.parameters.enumerated().map { index, parameter -> String in
                guard let label = parameter.firstName?.text, label != "_" else {
                    return "let p\(index)"
                }
                return "\(label): let p\(index)"
            }.joined(separator: ", ")

            let arguments = info.parameters.enumerated().map { index, parameter -> String in
                guard let label = parameter.firstName?.text, label != "_" else {
                    return "p\(index)"
                }
                return "\(label): p\(index)"
            }.joined(separator: ", ")

            return """
            case .\(info.name)(\(bindings)):
                        .\(info.name)(\(arguments))
            """
        }.joined(separator: "\n        ")

        return """
        static var inputToAction: @Sendable (Input) -> \(raw: enumName) {
            {
                switch $0 {
                \(raw: switchCases)
                }
            }
        }
        """
    }
}

public struct InputMarkerMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        []
    }
}

private extension EnumCaseDeclSyntax {
    var isMarkedAsInput: Bool {
        attributes.contains { attribute in
            guard case .attribute(let attributeSyntax) = attribute else {
                return false
            }

            return attributeSyntax.attributeName.trimmedDescription == "Input"
        }
    }
}
