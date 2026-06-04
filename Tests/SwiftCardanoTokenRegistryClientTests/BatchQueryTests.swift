import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry
@testable import SwiftCardanoTokenRegistryClient

@Suite("BatchQuery")
struct BatchQueryTests {

    @Test func requestInitFromSubjects() {
        let req = BatchQueryRequest(
            subjects: [Subject(unchecked: "a"), Subject(unchecked: "b")],
            properties: ["name", "ticker"]
        )
        #expect(req.subjects == ["a", "b"])
        #expect(req.properties == ["name", "ticker"])
    }

    @Test func requestInitFromStrings() {
        let req = BatchQueryRequest(subjects: ["a", "b"])
        #expect(req.subjects == ["a", "b"])
        #expect(req.properties == nil)
    }

    @Test func requestEncodesAsExpectedJSONShape() throws {
        let req = BatchQueryRequest(subjects: ["a"], properties: ["name"])
        let data = try JSONEncoder().encode(req)
        let json = String(data: data, encoding: .utf8) ?? ""
        #expect(json.contains("\"subjects\":[\"a\"]"))
        #expect(json.contains("\"properties\":[\"name\"]"))
    }

    @Test func requestOmitsPropertiesWhenNil() throws {
        let req = BatchQueryRequest(subjects: ["a"])
        let data = try JSONEncoder().encode(req)
        let json = String(data: data, encoding: .utf8) ?? ""
        #expect(!json.contains("\"properties\""))
    }

    @Test func responseDecodesFromJSON() throws {
        let json = #"""
        { "subjects": [
            \#(Fixtures.aliceEntryJSON)
        ] }
        """#
        let resp = try JSONDecoder().decode(BatchQueryResponse.self, from: Data(json.utf8))
        #expect(resp.subjects.count == 1)
        #expect(resp.subjects[0].subject?.value == "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
    }
}
