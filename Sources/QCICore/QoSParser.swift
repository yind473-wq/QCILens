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
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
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
    // The device description can spell these properties txQos/rxQos or txQoS/rxQoS.
    // Keep nested filter fields, but stop at the end of this object or the next direction.
    private static let directionKey = #"\b(?:tx|rx)qos\s*="#

    private static func direction(_ key: String, in flow: String) -> String {
        guard let start = flow.range(of: #"\b\#(key)\s*=\s*"#, options: .regularExpression) else { return "" }
        let tail = flow[start.upperBound...]
        let end = tail.range(of: directionKey, options: .regularExpression)?.lowerBound ?? tail.endIndex
        var depth = 0
        for i in tail[..<end].indices {
            switch tail[i] {
            case "<": depth += 1
            case ">":
                depth -= 1
                if depth <= 0 { return String(tail[..<i]) }
            default: break
            }
        }
        // A copied description can end in the middle of the filters.
        return String(tail[..<end])
    }

    public static func parse(_ raw: String) -> QoSSnapshot {
        // Only the numeric and boolean flow fields are parsed from the folded text.
        // Preserve the original spelling of the interface name below.
        let normalized = raw.lowercased()
            .replacingOccurrences(of: #"\\[nrt]"#, with: " ", options: .regularExpression)
        let parts = normalized.components(separatedBy: "ctcellularqosflow").dropFirst()
        let flows = parts.compactMap { part -> QoSFlow? in
            let firstDirection = part.range(of: directionKey, options: .regularExpression)
            let prefix = String(part[..<(firstDirection?.lowerBound ?? part.endIndex)])
            let tx = direction("txqos", in: part)
            let rx = direction("rxqos", in: part)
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
