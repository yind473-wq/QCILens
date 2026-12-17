import Foundation

public struct QoSFlow: Codable, Equatable, Sendable {
    public let flowID: Int?
    public let bearerID: Int?
    public let is5G: Bool?
    public let txQCI: Int?
    public let rxQCI: Int?
    public let txIPFamily: Int?
    public let rxIPFamily: Int?
}

public struct QoSSnapshot: Codable, Equatable, Sendable {
    public let interfaceName: String?
    public let flows: [QoSFlow]
    public var observedClasses: [Int] {
        Array(Set(flows.flatMap { [$0.txQCI, $0.rxQCI].compactMap { $0 } })).sorted()
    }
}

public enum QoSParser {
    private static func capture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }
    private static func number(_ name: String, in text: String) -> Int? {
        capture("\\b" + name + "\\s*=\\s*([0-9]+)\\b", in: text).flatMap(Int.init)
    }
    private static func validClass(_ value: Int?) -> Int? {
        guard let value, (1...255).contains(value) else { return nil }
        return value
    }
    public static func parse(_ raw: String) -> QoSSnapshot {
        // Each CTCellularQoSFlow record is independent. Do not copy a missing
        // uplink value from downlink, or from a neighboring flow.
        let parts = raw.components(separatedBy: "CTCellularQoSFlow").dropFirst()
        let flows = parts.compactMap { part -> QoSFlow? in
            let prefix = String(part.components(separatedBy: "txQoS=").first ?? "")
            let tx = capture(#"\btxQoS\s*=\s*(.*?)\brxQoS\s*="# , in: part.replacingOccurrences(of: "\n", with: " "))
                ?? capture(#"\btxQoS\s*=\s*(.*)"#, in: part.replacingOccurrences(of: "\n", with: " ")) ?? ""
            let rx = capture(#"\brxQoS\s*=\s*(.*)"#, in: part.replacingOccurrences(of: "\n", with: " ")) ?? ""
            let txQCI = validClass(number("qci", in: tx))
            let rxQCI = validClass(number("qci", in: rx))
            let flowID = number("flowId", in: prefix)
            guard flowID != nil || txQCI != nil || rxQCI != nil else { return nil }
            let flag = capture(#"\bis5G\s*=\s*(true|false)\b"#, in: prefix)
            return QoSFlow(flowID: flowID, bearerID: number("bearerId", in: prefix), is5G: flag.map { $0 == "true" }, txQCI: txQCI, rxQCI: rxQCI, txIPFamily: number("ipFamilyProtocol", in: tx), rxIPFamily: number("ipFamilyProtocol", in: rx))
        }
        return QoSSnapshot(interfaceName: capture(#"\binterfaceName\s*=\s*([A-Za-z0-9_]+)"#, in: raw), flows: flows)
    }
}
