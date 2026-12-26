import Foundation

/// Val represents the core functionality of Haystack types, specifically
/// hashability, equatability, JSON coding, and zinc coding.
public protocol Val: Codable, Hashable, Sendable {
    static var valType: ValType { get }
    func toZinc() -> String
}

extension Val {
    func equals(_ other: any Val) -> Bool {
        guard let otherAsMyType = other as? Self else {
            return false
        }

        return self == otherAsMyType
    }

    func coerce<T: Val>(to _: T.Type) throws -> T {
        guard let coercedSelf = self as? T else {
            throw ValError.cannotBeCoerced(toZinc(), T.valType)
        }
        return coercedSelf
    }
}

public enum ValType: String, CaseIterable, Sendable {
    case Bool
    case Coord
    case Date
    case DateTime
    case Dict
    case Grid
    case List
    case Marker
    case NA
    case Null
    case Number
    case Ref
    case Remove
    case Str
    case Symbol
    case Time
    case Uri
    case XStr

    var type: any Val.Type {
        switch self {
        case .Bool: return Swift.Bool.self
        case .Coord: return Haystack.Coord.self
        case .Date: return Haystack.Date.self
        case .DateTime: return Haystack.DateTime.self
        case .Dict: return Haystack.Dict.self
        case .Grid: return Haystack.Grid.self
        case .List: return Haystack.List.self
        case .Marker: return Haystack.Marker.self
        case .NA: return Haystack.NA.self
        case .Null: return Haystack.Null.self
        case .Number: return Haystack.Number.self
        case .Ref: return Haystack.Ref.self
        case .Remove: return Haystack.Remove.self
        case .Str: return String.self
        case .Symbol: return Haystack.Symbol.self
        case .Time: return Haystack.Time.self
        case .Uri: return Haystack.Uri.self
        case .XStr: return Haystack.XStr.self
        }
    }
}

extension ValType {
    private enum KindCodingKey: CodingKey {
        case _kind
    }

    static func decodeVal(from decoder: Decoder) throws -> any Val {
        if let keyed = try? decoder.container(keyedBy: KindCodingKey.self) {
            guard keyed.contains(._kind) else {
                return try Haystack.Dict(from: decoder)
            }

            let kind = try keyed.decode(String.self, forKey: ._kind)
            do {
                switch kind {
                case Haystack.Coord.kindValue: return try Haystack.Coord(from: decoder)
                case Haystack.Date.kindValue: return try Haystack.Date(from: decoder)
                case Haystack.DateTime.kindValue: return try Haystack.DateTime(from: decoder)
                case Haystack.Dict.kindValue: return try Haystack.Dict(from: decoder)
                case Haystack.Grid.kindValue: return try Haystack.Grid(from: decoder)
                case Haystack.Marker.kindValue: return try Haystack.Marker(from: decoder)
                case Haystack.NA.kindValue: return try Haystack.NA(from: decoder)
                case Haystack.Number.kindValue: return try Haystack.Number(from: decoder)
                case Haystack.Ref.kindValue: return try Haystack.Ref(from: decoder)
                case Haystack.Remove.kindValue: return try Haystack.Remove(from: decoder)
                case Haystack.Symbol.kindValue: return try Haystack.Symbol(from: decoder)
                case Haystack.Time.kindValue: return try Haystack.Time(from: decoder)
                case Haystack.Uri.kindValue: return try Haystack.Uri(from: decoder)
                case Haystack.XStr.kindValue: return try Haystack.XStr(from: decoder)
                default:
                    throw DecodingError.dataCorruptedError(
                        forKey: ._kind,
                        in: keyed,
                        debugDescription: "Unknown Haystack `_kind`: `\"\(kind)\"`"
                    )
                }
            } catch let error as DecodingError {
                throw error
            } catch {
                throw DecodingError.dataCorrupted(
                    .init(
                        codingPath: decoder.codingPath,
                        debugDescription: "Failed to decode Haystack `\(kind)` value",
                        underlyingError: error
                    )
                )
            }
        }

        if (try? decoder.unkeyedContainer()) != nil {
            return try Haystack.List(from: decoder)
        }

        let single = try decoder.singleValueContainer()
        if single.decodeNil() {
            return null
        }
        if let bool = try? single.decode(Swift.Bool.self) {
            return bool
        }
        if let number = try? single.decode(Double.self) {
            return Haystack.Number(number)
        }
        if let string = try? single.decode(String.self) {
            return string
        }

        throw DecodingError.typeMismatch(
            (any Val).self,
            .init(
                codingPath: decoder.codingPath,
                debugDescription: "Value could not be decoded as any Haystack `Val`"
            )
        )
    }
}
