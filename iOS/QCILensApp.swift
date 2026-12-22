import SwiftUI
import Combine
import UniformTypeIdentifiers

@main struct QCILensApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

private struct Reading: Codable, Identifiable {
    var id = UUID()
    let time: Date
    let origin: String
    let snapshot: QoSSnapshot
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("qcilens.autoScan") private var autoScan = true
    @AppStorage("qcilens.intervalSeconds") private var intervalSeconds = 3
    @State private var readings: [Reading] = []
    @State private var raw = ""
    @State private var message = "尚未检测"
    @State private var busy = false
    @State private var imported = ""
    @State private var showImport = false
    @State private var last: Reading?
    @State private var lastAttempt: Date?
    @State private var lastAutoRecord: QoSSnapshot?
    @State private var pendingID: UUID?
    @State private var initialized = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let historyKey = "qcilens.readings.v1"

    var body: some View {
        NavigationStack {
            List {
                Section("当前观测 · \(last?.origin ?? "未采集")") {
                    Text(last?.snapshot.observedClasses.map(String.init).joined(separator: " / ").nonEmpty ?? "—")
                        .font(.system(size: 54, weight: .bold, design: .rounded)).foregroundStyle(.blue)
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                    if let last {
                        Text("采集时间：\(last.time.formatted(date: .omitted, time: .standard))")
                            .font(.caption).foregroundStyle(.secondary)
                        HStack(spacing: 16) {
                            metric("上行 TX", last.snapshot.flows.compactMap(\.txQCI))
                            metric("下行 RX", last.snapshot.flows.compactMap(\.rxQCI))
                        }
                        Text("接口：\(last.snapshot.interfaceName ?? "未知")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Toggle("自动检测", isOn: $autoScan)
                    Picker("前台刷新间隔", selection: $intervalSeconds) {
                        Text("3 秒").tag(3)
                        Text("10 秒").tag(10)
                        Text("30 秒").tag(30)
                    }
                    Text("仅在应用处于前台时自动读取；相同观测不会重复写入历史。")
                        .font(.caption).foregroundStyle(.secondary)
                    Button { scan(automatic: false) } label: {
                        HStack { Label("读取当前蜂窝 QoS", systemImage: "antenna.radiowaves.left.and.right"); Spacer(); if busy { ProgressView() } }
                    }.disabled(busy)
                    Button("导入原始数据（备用）") { autoScan = false; showImport = true }.disabled(busy)
                }
                if let snapshot = last?.snapshot {
                    Section("QoS Flows · \(snapshot.flows.count)") {
                        ForEach(Array(snapshot.flows.enumerated()), id: \.offset) { _, flow in
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Flow \(show(flow.flowID)) · Bearer \(show(flow.bearerID))").font(.headline)
                                Text("上行 \(show(flow.txQCI))   /   下行 \(show(flow.rxQCI))").monospacedDigit()
                                Text("5G 标记：\(flow.is5G.map { $0 ? "true" : "false" } ?? "未知") · IP 协议值 \(show(flow.txIPFamily)) / \(show(flow.rxIPFamily))").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section("本地历史（最多 100 条）") {
                    ForEach(readings) { reading in
                        VStack(alignment: .leading) {
                            Text("\(reading.snapshot.observedClasses.map(String.init).joined(separator: "/")) · \(reading.origin)")
                            Text(reading.time.formatted()).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if !readings.isEmpty {
                        ShareLink(item: exportJSON()) { Label("分享结构化 JSON", systemImage: "square.and.arrow.up") }
                        Button("清除历史", role: .destructive) { readings = []; lastAutoRecord = nil; save() }
                    }
                }
                if !raw.isEmpty {
                    Section("原始数据（仅本次）") { Text(raw).font(.system(.caption, design: .monospaced)).textSelection(.enabled) }
                }
                Section("解释与限制") {
                    Text("qci 是系统返回字段，5G 时不自动断言它等于标准 5QI。QoS 类别不代表实测网速、延迟或 SIM 套餐等级。私有接口可能不可用；不会模拟成功。历史只保存解析字段，不保存原始日志。")
                        .font(.footnote)
                }
            }.navigationTitle("QCI Lens")
            .sheet(isPresented: $showImport) {
                NavigationStack {
                    TextEditor(text: $imported).font(.system(.body, design: .monospaced)).padding()
                        .navigationTitle("粘贴原始数据")
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("取消") { showImport = false } }
                            ToolbarItem(placement: .confirmationAction) { Button("解析") { ingest(imported, origin: "手动导入"); imported = ""; showImport = false }.disabled(imported.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                        }
                }
            }
            .onAppear {
                if !initialized {
                    initialized = true
                    if let data = UserDefaults.standard.data(forKey: historyKey),
                       let saved = try? JSONDecoder().decode([Reading].self, from: data) {
                        readings = Array(saved.prefix(100))
                    }
                }
                if autoScan && scenePhase == .active { scan(automatic: true) }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active && autoScan && !showImport { scan(automatic: true) }
            }
            .onChange(of: autoScan) { enabled in
                if enabled && scenePhase == .active && !showImport { scan(automatic: true) }
            }
            .onReceive(timer) { now in
                guard autoScan, scenePhase == .active, !showImport, !busy else { return }
                let elapsed = lastAttempt.map { now.timeIntervalSince($0) } ?? .infinity
                if elapsed >= Double(max(3, intervalSeconds)) { scan(automatic: true) }
            }
        }
    }
    private func show(_ value: Int?) -> String { value.map(String.init) ?? "未知" }
    private func metric(_ label: String, _ values: [Int]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(Array(Set(values)).sorted().map(String.init).joined(separator: " / ").nonEmpty ?? "未知")
                .font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func scan(automatic: Bool) {
        guard !busy, scenePhase == .active, !showImport else { return }
        busy = true
        lastAttempt = Date()
        let requestID = UUID()
        pendingID = requestID
        last = nil
        raw = ""
        message = "正在读取 iOS 蜂窝连接状态…"
        // Do not queue repeated requests if the private synchronous API stalls.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            if pendingID == requestID && busy {
                message = "系统接口尚未返回。为避免重叠请求，自动检测将等待本次调用结束；如长期无响应，请退出并重新打开应用。"
            }
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let result = TelephonyReader.readSnapshot()
            DispatchQueue.main.async {
                guard pendingID == requestID else { return }
                pendingID = nil
                busy = false
                lastAttempt = Date()
                if let error = result["error"] {
                    lastAutoRecord = nil
                    message = "读取失败：\(error)"
                    return
                }
                ingest(result["raw"] ?? "", origin: "实时读取", automatic: automatic)
            }
        }
    }
    private func ingest(_ input: String, origin: String, automatic: Bool = false) {
        raw = input
        last = nil
        let snapshot = QoSParser.parse(input)
        guard !snapshot.observedClasses.isEmpty else {
            lastAutoRecord = nil
            if input.localizedCaseInsensitiveContains("qci") {
                message = "数据中有 QCI 字段，但未能识别有效的上行或下行数值。请核对下方原始数据。"
            } else {
                message = "本次数据中没有 QCI 字段。请确认蜂窝数据已开启。"
            }
            return
        }
        let reading = Reading(time: Date(), origin: origin, snapshot: snapshot)
        last = reading
        message = "已从系统描述或导入数据提取字段，非测速结果。"
        if !automatic || lastAutoRecord != snapshot {
            readings.insert(reading, at: 0)
            readings = Array(readings.prefix(100))
            save()
        }
        if origin == "实时读取" { lastAutoRecord = snapshot }
    }
    private func save() { if let data = try? JSONEncoder().encode(readings) { UserDefaults.standard.set(data, forKey: historyKey) } }
    private func exportJSON() -> String {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]; encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(readings) else { return "[]" }; return String(decoding: data, as: UTF8.self)
    }
}
private extension String { var nonEmpty: String? { isEmpty ? nil : self } }
