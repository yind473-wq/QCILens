# QCI Lens / 蜂窝 QoS 观察器

实验性 iOS 蜂窝 QoS 只读工具（0.2.0）。默认打开应用即尝试读取 CoreTelephonyClient.getInternetConnectionStateSync:，支持前台每 3/10/30 秒自动刷新、独立解析上下行 QCI、多 QoS 流、手动导入原始数据及本地历史 JSON 导出。相同观测自动去重，最多保存 100 条结构化记录；不自动上传原始数据，不伪造观测。

## 安装及构建

iOS 16+，SwiftUI，XcodeGen。运行 swift test、brew install xcodegen、xcodegen generate 后在 Xcode 打开 QCILens.xcodeproj，选择自己的签名团队及真实 iPhone。

GitHub Actions 的 Build unsigned iPhone IPA 工作流在 main 推送时触发，也可手动运行。成功后在 Actions 运行详情中的 Artifacts 下载 QCILens-unsigned-IPA，解压得到 QCILens-unsigned.ipa。使用真机 SDK 编译，不是模拟器包。普通 iPhone 无法直接安装未签名 IPA，必须合法签名并获得设备授权。

## 限制与验证

私有 CoreTelephony 接口不保证可用；不提供额外私有 entitlement，不修改或绕过系统权限，模拟器不能读取蜂窝调制解调器。读取失败会显示错误，可手动导入数据。并非 App Store 版本，真机实时读取尚未验证。qci 是系统字段，不能直接等同 5QI 或 SIM 套餐优先级，也不是网速或实测延迟。解析核心有八项 XCTest，iOS 编译与签名需另行验证。

## 来源与许可

参考 [DevelopCubeLab/CellularInfo](https://github.com/DevelopCubeLab/CellularInfo) (GPL-3.0) 中 CoreTelephonyController.swift 和 CoreTelephonyClient.h 的只读连接状态接口说明；解析器、界面和最小调用桥接为独立编写。项目采用 GPL-3.0-only，见 LICENSE。由 AI 辅助开发，欢迎人工审查与真机验证。提交问题时请脱敏，不要公开 IMSI、ICCID、电话号码、完整 IP 或位置。

标准参考：[3GPP TS 23.203](https://www.3gpp.org/dynareport/23203.htm)、[3GPP TS 23.501](https://www.3gpp.org/dynareport/23501.htm)。
