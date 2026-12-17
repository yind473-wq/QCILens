import XCTest
@testable import QCICore

final class QoSParserTests: XCTestCase {
    func testTwoFlows() {
        let raw = """
        <CTDataConnectionStatus interfaceName=pdp_ip0, qosFlows=[(
        <CTCellularQoSFlow flowId=101, bearerId=49, is5G=true, txQoS=<CTQoS qci=6, ipFamilyProtocol=4>, rxQoS=<CTQoS qci=6, ipFamilyProtocol=4>>,
        <CTCellularQoSFlow flowId=102, bearerId=49, is5G=true, txQoS=<CTQoS qci=6, ipFamilyProtocol=41>, rxQoS=<CTQoS qci=6, ipFamilyProtocol=41>>)]>
        """
        let result = QoSParser.parse(raw)
        XCTAssertEqual(result.interfaceName, "pdp_ip0")
        XCTAssertEqual(result.flows.count, 2)
        XCTAssertEqual(result.observedClasses, [6])
        XCTAssertEqual(result.flows[0].txIPFamily, 4)
        XCTAssertEqual(result.flows[1].rxIPFamily, 41)
        XCTAssertEqual(result.flows[0].is5G, true)
    }
    func testAsymmetric() {
        let f = QoSParser.parse("CTCellularQoSFlow flowId=1, is5G=false, txQoS=<CTQoS qci=7>, rxQoS=<CTQoS qci=9>").flows[0]
        XCTAssertEqual(f.txQCI, 7); XCTAssertEqual(f.rxQCI, 9); XCTAssertEqual(f.is5G, false)
    }
    func testMissingDirection() {
        let result = QoSParser.parse("CTCellularQoSFlow flowId=1, txQoS=<CTQoS qci=6> CTCellularQoSFlow flowId=2, rxQoS=<CTQoS qci=9>")
        XCTAssertEqual(result.flows[0].rxQCI, nil)
        XCTAssertEqual(result.flows[1].txQCI, nil)
        XCTAssertEqual(result.observedClasses, [6,9])
    }
    func testNoData() { XCTAssertEqual(QoSParser.parse("permission denied").observedClasses, []) }
    func testInvalidClass() { XCTAssertEqual(QoSParser.parse("CTCellularQoSFlow flowId=1, txQoS=<CTQoS qci=0>, rxQoS=<CTQoS qci=256>").observedClasses, []) }
    func testUnrelatedQCI() { XCTAssertEqual(QoSParser.parse("qci=6").observedClasses, []) }
    func testMultiline() { XCTAssertEqual(QoSParser.parse("CTCellularQoSFlow flowId=1,\ntxQoS=<CTQoS\nqci=6>,\nrxQoS=<CTQoS qci=8>").observedClasses, [6,8]) }
    func testSystemDescriptionWithQuotedFlowsAndNestedFilters() {
        let raw = #"""
        <CTDataConnectionStatus pdp=0, interfaceName=pdp_ip0, state=2, ipFamily=3, qosFlows=[(
        "<CTCellularQoSFlow 0x123, flowId=112737, bearerId=49, is5G=true, txQoS=<CTQoS 0x124, qci=6, filters=(\n \"<CTIPFilter 0x125, id=271, precedence=255, ipProtocol=0, ipFamilyProtocol=4>\"\n)>, rxQoS=<CTQoS 0x126, qci=6, filters=(\n \"<CTIPFilter 0x127, id=271, precedence=255, ipProtocol=0, ipFamilyProtocol=4>\"\n)>>",
        "<CTCellularQoSFlow 0x128, flowId=112738, bearerId=49, is5G=true, txQoS=<CTQoS 0x129, qci=6, filters=(\n \"<CTIPFilter 0x130, id=271, ipFamilyProtocol=41>\"\n)>, rxQoS=<CTQoS 0x131, qci=6, filters=(\n \"<CTIPFilter 0x132, id=271, ipFamilyProtocol=41>\"\n)>>"
        )]>
        """#
        let snapshot = QoSParser.parse(raw)
        XCTAssertEqual(snapshot.interfaceName, "pdp_ip0")
        XCTAssertEqual(snapshot.observedClasses, [6])
        XCTAssertEqual(snapshot.flows.count, 2)
        XCTAssertEqual(snapshot.flows.map(\.txQCI), [6, 6])
        XCTAssertEqual(snapshot.flows.map(\.rxQCI), [6, 6])
        XCTAssertEqual(snapshot.flows.map(\.txIPFamily), [4, 41])
        XCTAssertEqual(snapshot.flows.map(\.rxIPFamily), [4, 41])
    }
}
