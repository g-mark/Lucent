#if os(macOS) && arch(arm64)
import LucentMacros
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

final class InputsMacroTests: XCTestCase {
    func testGeneratesInputEnumAndActionMapperForMarkedCases() {
        assertMacroExpansion(
            """
            @Inputs
            enum Action {
                case viewDidAppear
                @Input case searchCompleted(Result<[Food], Error>)
                @Input case restoreDraft(draft: Draft, animated: Bool)
            }
            """,
            expandedSource: """
            enum Action {
                case viewDidAppear
                case searchCompleted(Result<[Food], Error>)
                case restoreDraft(draft: Draft, animated: Bool)
            }

            enum Input: Sendable {
                case searchCompleted(Result<[Food], Error>)
                case restoreDraft(draft: Draft, animated: Bool)
            }

            static var inputToAction: @Sendable (Input) -> Action {
                {
                    switch $0 {
                    case .searchCompleted(let p0):
                        .searchCompleted(p0)
                    case .restoreDraft(draft: let p0, animated: let p1):
                        .restoreDraft(draft: p0, animated: p1)
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testMarksEveryCaseInAMarkedMultiCaseDeclaration() {
        assertMacroExpansion(
            """
            @Inputs
            enum Action {
                @Input case started, finished(result: Result<Void, Error>)
            }
            """,
            expandedSource: """
            enum Action {
                case started, finished(result: Result<Void, Error>)
            }

            enum Input: Sendable {
                case started
                case finished(result: Result<Void, Error>)
            }

            static var inputToAction: @Sendable (Input) -> Action {
                {
                    switch $0 {
                    case .started:
                        .started
                    case .finished(result: let p0):
                        .finished(result: p0)
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testRejectsNonEnumDeclarations() {
        assertMacroExpansion(
            """
            @Inputs
            struct Action {
            }
            """,
            expandedSource: """
            struct Action {
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@Inputs can only be applied to an enum", line: 1, column: 1)
            ],
            macros: testMacros
        )
    }
}

private let testMacros: [String: Macro.Type] = [
    "Input": InputMarkerMacro.self,
    "Inputs": InputsMacro.self
]
#endif
