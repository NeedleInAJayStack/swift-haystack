import Foundation

/// Dict (or dictionary) is the primary collection data type in Haystack. Dicts are an unordered collection of
/// name/value pairs that we call *tags*. The name keys of a dict are restricted to ASCII letters, digits and
/// underbar as discussed in the
/// [names](https://project-haystack.org/doc/docHaystack/Kinds#names)
/// section. The values may be be any other valid Haystack data type.
///
/// [Docs](https://project-haystack.org/doc/docHaystack/Kinds#dict)
public struct Dict: Val {
    public static var valType: ValType { .Dict }

    public static func empty() -> Dict {
        return Dict([:])
    }

    public private(set) var elements: [String: any Val]

    public init(_ elements: [String: any Val]) {
        self.elements = elements
    }

    public func trap(_ name: String) throws -> any Val {
        guard let fieldVal = elements[name], !(fieldVal is Null) else {
            throw DictError.tagNotFound(name)
        }
        return fieldVal
    }

    public func trap<T: Val>(_ name: String, as _: T.Type) throws -> T {
        guard let fieldVal = elements[name], !(fieldVal is Null) else {
            throw DictError.tagNotFound(name)
        }
        return try fieldVal.coerce(to: T.self)
    }

    public func get(_ name: String) throws -> (any Val)? {
        guard let fieldVal = elements[name], !(fieldVal is Null) else {
            return nil
        }
        return fieldVal
    }

    public func get<T: Val>(_ name: String, as _: T.Type) throws -> T? {
        guard let fieldVal = elements[name], !(fieldVal is Null) else {
            return nil
        }
        return try fieldVal.coerce(to: T.self)
    }

    public func has(_ name: String) -> Bool {
        return elements.keys.contains(name)
    }

    /// Converts to Zinc formatted string.
    /// See [Zinc Literals](https://project-haystack.org/doc/docHaystack/Zinc#literals)
    public func toZinc() -> String {
        return toZinc(withBraces: true)
    }

    func toZinc(withBraces: Bool) -> String {
        let zincElements = elements.keys.sorted().map { key in
            "\(key):\(elements[key]!.toZinc())"  // unwrap is safe due to immutability
        }
        let zinc = zincElements.joined(separator: " ")

        if withBraces {
            return "{\(zinc)}"
        } else {
            return zinc
        }
    }
}

// Dict + Codable
extension Dict {
    internal static let kindValue = "dict"

    /// Read from decodable data
    /// See [JSON format](https://project-haystack.org/doc/docHaystack/Json#dict)
    public init(from decoder: Decoder) throws {
        guard let container = try? decoder.container(keyedBy: DictCodingKey.self) else {
            throw DecodingError.typeMismatch(
                Self.self,
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "Dict representation must be an object"
                )
            )
        }

        if container.contains(DictCodingKey._kind) {
            guard
                let value = try? container.decode(String.self, forKey: DictCodingKey._kind),
                value == Self.kindValue
            else {
                throw DecodingError.typeMismatch(
                    Self.self,
                    .init(
                        codingPath: container.codingPath + [DictCodingKey._kind],
                        debugDescription: "Expected `_kind` to have value `\"\(Self.kindValue)\"`"
                    )
                )
            }
        }

        var elements = [String: any Val]()
        for key in container.allKeys where key.stringValue != DictCodingKey._kind.stringValue {
            let valueDecoder = try container.superDecoder(forKey: key)
            elements[key.stringValue] = try ValType.decodeVal(from: valueDecoder)
        }
        self.elements = elements
    }

    /// Write to encodable data
    /// See [JSON format](https://project-haystack.org/doc/docHaystack/Json#dict)
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: DictCodingKey.self)
        for (key, value) in elements {
            guard let codingKey = DictCodingKey(stringValue: key) else {
                throw EncodingError.invalidValue(
                    self,
                    .init(
                        codingPath: [],
                        debugDescription: "CodingKey not found: \(key)"
                    )
                )
            }

            try container.encode(value, forKey: codingKey)
        }
    }

    private struct DictCodingKey: CodingKey {
        static let _kind = DictCodingKey("_kind")

        let stringValue: String
        let intValue: Int?

        init(_ stringValue: String) {
            self.stringValue = stringValue
            intValue = Int(stringValue)
        }

        init?(stringValue: String) {
            self.init(stringValue)
        }

        init?(intValue: Int) {
            stringValue = "\(intValue)"
            self.intValue = intValue
        }
    }
}

// Dict + Equatable
extension Dict {
    public static func == (lhs: Dict, rhs: Dict) -> Bool {
        guard lhs.elements.count == rhs.elements.count else {
            return false
        }

        guard lhs.elements.keys == rhs.elements.keys else {
            return false
        }

        for key in lhs.elements.keys {
            guard
                let lhsValue = lhs.elements[key],
                let rhsValue = rhs.elements[key]
            else {
                return false
            }

            guard lhsValue.equals(rhsValue) else {
                return false
            }
        }

        return true
    }
}

// Dict + Hashable
extension Dict {
    public func hash(into hasher: inout Hasher) {
        for (key, value) in elements {
            hasher.combine(key)
            hasher.combine(value)
        }
    }
}

// Dict + Collection
extension Dict: Collection {
    public var startIndex: Dictionary<String, any Val>.Index {
        elements.keys.startIndex
    }

    public var endIndex: Dictionary<String, any Val>.Index {
        elements.keys.endIndex
    }

    public subscript(position: Dictionary<String, any Val>.Index) -> (key: String, value: any Val) {
        return elements[position]
    }

    public func index(after i: Dictionary<String, any Val>.Index)
        -> Dictionary<String, any Val>.Index
    {
        return elements.index(after: i)
    }
}

// Convenience string accessor
extension Dict {
    public subscript(key: String) -> (any Val)? {
        get {
            let val = elements[key]
            guard !(val is Null) else {
                return nil
            }
            return val
        }
        set {
            elements[key] = newValue
        }
    }
}

extension Dict: ExpressibleByDictionaryLiteral {
    /// Creates an instance initialized with the given key-value pairs.
    public init(dictionaryLiteral elementLiterals: (String, any Val)...) {
        var elements = [String: any Val](minimumCapacity: elementLiterals.count)
        for (key, value) in elementLiterals {
            elements[key] = value
        }
        self.elements = elements
    }
}

public enum DictError: Error {
    case tagNotFound(String)
}
