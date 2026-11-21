import Foundation

public struct SequenceAction: Codable, Equatable, Sendable {
    public let type: String

    public init(type: String) {
        self.type = type
    }
}

public struct KeySequence: Equatable, Sendable {
    public let keys: [String]
    public let name: String
    public let action: SequenceAction
    /// A disabled sequence is still recognised (so its letters never leak into the sheet)
    /// but its action must never be executed.
    public let enabled: Bool

    public init(keys: [String], name: String, action: SequenceAction, enabled: Bool) {
        self.keys = keys
        self.name = name
        self.action = action
        self.enabled = enabled
    }
}

public enum SequenceFileError: Error, Equatable, CustomStringConvertible {
    case unreadable(String)
    case badKeys(name: String, keys: String)
    case conflict(String, String)

    public var description: String {
        switch self {
        case .unreadable(let why): "The sequence file could not be read: \(why)"
        case .badKeys(let name, let keys): "\"\(name)\" has keys \"\(keys)\"; keys must be single letters or digits separated by spaces"
        case .conflict(let a, let b): "\"\(a)\" and \"\(b)\" clash: one is the same as, or the start of, the other"
        }
    }
}

public enum SequenceLookup: Equatable, Sendable {
    case complete(KeySequence)
    case prefix(nextKeys: [String])
    case invalid
}

public struct SequenceTable: Sendable {
    public static let empty = SequenceTable(unchecked: [])

    public let sequences: [KeySequence]

    private init(unchecked sequences: [KeySequence]) {
        self.sequences = sequences
    }

    public init(sequences: [KeySequence]) throws {
        for (index, a) in sequences.enumerated() {
            for b in sequences[(index + 1)...] {
                let (short, long) = a.keys.count <= b.keys.count ? (a, b) : (b, a)
                if long.keys.starts(with: short.keys) {
                    throw SequenceFileError.conflict(short.name, long.name)
                }
            }
        }
        self.sequences = sequences
    }

    public init(jsonData: Data) throws {
        struct File: Decodable {
            struct Entry: Decodable {
                let keys: String
                let name: String
                let action: SequenceAction
                let enabled: Bool
            }
            let sequences: [Entry]
        }

        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: jsonData)
        } catch {
            throw SequenceFileError.unreadable(String(describing: error))
        }

        try self.init(sequences: file.sequences.map { entry in
            let tokens = entry.keys.split(separator: " ").map(String.init)
            let keys = tokens.compactMap(Self.normalizeKey)
            guard !keys.isEmpty, keys.count == tokens.count else {
                throw SequenceFileError.badKeys(name: entry.name, keys: entry.keys)
            }
            return KeySequence(keys: keys, name: entry.name, action: entry.action, enabled: entry.enabled)
        })
    }

    /// A sequence key is one ASCII letter or digit, compared case-insensitively.
    public static func normalizeKey(_ characters: String) -> String? {
        guard characters.count == 1, let c = characters.first, c.isASCII, c.isLetter || c.isNumber else {
            return nil
        }
        return characters.uppercased()
    }

    public func nextKeys(after typed: [String]) -> [String] {
        let next = sequences
            .filter { $0.keys.count > typed.count && $0.keys.starts(with: typed) }
            .map { $0.keys[typed.count] }
        return Set(next).sorted()
    }

    public func lookup(_ typed: [String]) -> SequenceLookup {
        if let match = sequences.first(where: { $0.keys == typed }) {
            return .complete(match)
        }
        let next = nextKeys(after: typed)
        return next.isEmpty ? .invalid : .prefix(nextKeys: next)
    }
}
