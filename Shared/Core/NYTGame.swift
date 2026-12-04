import Foundation

/// Every puzzle Unlockle knows about. Add a case here, then (optionally) a
/// parser in `ParserRegistry` to move it from Honor to Verified.
enum NYTGame: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case wordle
    case connections
    case strands
    case mini
    case spellingBee
    case letterBoxed
    case tiles
    case sudoku
    case pips
    case crossword

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .wordle: "Wordle"
        case .connections: "Connections"
        case .strands: "Strands"
        case .mini: "The Mini"
        case .spellingBee: "Spelling Bee"
        case .letterBoxed: "Letter Boxed"
        case .tiles: "Tiles"
        case .sudoku: "Sudoku"
        case .pips: "Pips"
        case .crossword: "The Crossword"
        }
    }

    /// The name as it reads mid-sentence: "yesterday's Mini", not "yesterday's The Mini".
    var shortName: String {
        switch self {
        case .mini: "Mini"
        case .crossword: "Crossword"
        default: displayName
        }
    }

    var symbolName: String {
        switch self {
        case .wordle: "square.grid.3x3.fill"
        case .connections: "square.grid.2x2.fill"
        case .strands: "point.3.connected.trianglepath.dotted"
        case .mini: "squareshape.split.2x2"
        case .spellingBee: "hexagon.fill"
        case .letterBoxed: "square.dashed"
        case .tiles: "square.stack.3d.up.fill"
        case .sudoku: "number.square.fill"
        case .pips: "circle.grid.2x2.fill"
        case .crossword: "rectangle.split.3x3"
        }
    }
}

/// How a game proves you finished it.
enum VerificationMode: String, Codable, Sendable {
    /// You share or paste the result and a parser checks it.
    case verified
    /// You tap "I finished it". We trust you.
    case honor
}
