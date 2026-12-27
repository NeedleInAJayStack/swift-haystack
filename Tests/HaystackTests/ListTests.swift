import Foundation
import Haystack
import Testing

struct ListTests {
    @Test func jsonCoding() throws {
        let value: List = [
            true,
            "abc",
            Number(42, unit: "furloghs"),
            List([
                false,
                "xyz",
            ]),
        ]
        let jsonString =
            #"[true,"abc",{"_kind":"number","val":42,"unit":"furloghs"},[false,"xyz"]]"#

        // Must encode/decode b/c JSON ordering is not deterministic
        let encodedData = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(List.self, from: encodedData) == value)

        let decodedData = try #require(jsonString.data(using: .utf8))
        #expect(try JSONDecoder().decode(List.self, from: decodedData) == value)
    }

    @Test func jsonCoding_allTypes() throws {
        let value = try List([
            null,
            true,
            false,
            Number(42),
            Number(12.5, unit: "kWh"),
            Number.infinity,
            "abc",
            marker,
            na,
            remove,
            Coord(latitude: 40, longitude: -111.84),
            Date(year: 2020, month: 1, day: 2),
            Time(hour: 7, minute: 8, second: 9),
            DateTime(
                year: 2020,
                month: 1,
                day: 2,
                hour: 3,
                minute: 4,
                second: 5,
                gmtOffset: 0,
                timezone: DateTime.utcName
            ),
            Ref("123-abc", dis: "Name"),
            Symbol("tagName"),
            Uri("https://project-haystack.org/"),
            XStr(type: "Span", val: "today"),
            Dict(["nested": true]),
            List([Number(1), "two"]),
            GridBuilder().addCol(name: "a").addRow(["a": "b"]).toGrid(),
        ])

        let encodedData = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(List.self, from: encodedData) == value)
    }

    @Test func jsonDecoding_unknownKindThrows() throws {
        let data = try #require(#"[{"_kind":"unknown"}]"#.data(using: .utf8))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(List.self, from: data)
        }
    }

    @Test func jsonDecoding_malformedKnownKindThrows() throws {
        let badRef = try #require(#"[{"_kind":"ref","val":"bad!","dis":null}]"#.data(using: .utf8))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(List.self, from: badRef)
        }

        let badDateTime = try #require(
            #"[{"_kind":"dateTime","val":"not-a-date"}]"#.data(using: .utf8)
        )
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(List.self, from: badDateTime)
        }

        let nonStringKind = try #require(#"[{"_kind":123}]"#.data(using: .utf8))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(List.self, from: nonStringKind)
        }
    }

    @Test func toZinc() throws {
        #expect(
            List([
                true,
                "abc",
                Number(42, unit: "furloghs"),
                List([
                    false,
                    "xyz",
                ]),
            ]).toZinc()
                == #"[T, "abc", 42furloghs, [F, "xyz"]]"#
        )
    }

    @Test func equatable() {
        // Test basic
        #expect(List(["a"]) == List(["a"]))
        #expect(List(["a"]) != List(["b"]))

        // Test element count matters
        #expect(List(["a", "a"]) != List(["a"]))
        #expect(List(["a"]) != List(["a", "a"]))

        // Test order matters
        #expect(List(["a", "b"]) != List(["b", "a"]))

        // Test nested
        #expect(
            List([
                true,
                "abc",
                Number(42, unit: "furloghs"),
                List([
                    false,
                    "xyz",
                ]),
            ])
                == List([
                    true,
                    "abc",
                    Number(42, unit: "furloghs"),
                    List([
                        false,
                        "xyz",
                    ]),
                ])
        )
        #expect(
            List([
                true,
                "abc",
                Number(42, unit: "furloghs"),
                List([
                    false,
                    "xyz",
                ]),
            ])
                != List([
                    true,
                    "abc",
                    Number(42, unit: "furloghs"),
                    List([
                        true,
                        "xyz",
                    ]),
                ])
        )
    }

    @Test func collection() {
        let list: List = [
            true,
            "abc",
            Number(42, unit: "furloghs"),
            List([true, "xyz"]),
        ]

        // Test index access
        #expect(list[0] as? Bool == true)
        #expect(list[1] as? String == "abc")
        #expect((list[2] as? Number) == Number(42, unit: "furloghs"))
        #expect((list[3] as? List) == [true, "xyz"])

        // Test loop
        for (i, element) in list.enumerated() {
            switch i {
            case 0: #expect(element as? Bool == true)
            case 1: #expect(element as? String == "abc")
            case 2: #expect((element as? Number) == Number(42, unit: "furloghs"))
            case 3: #expect((element as? List) == [true, "xyz"])
            default: break
            }
        }
    }
}
