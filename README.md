# 酷态科流光（CuktechPulse）

为 **CUKTECH 10 GaN Charger Ultra（酷态科 10 号超级电能充 Ultra）** 打造的原生 iOS 监控与控制应用，采用 **Material 3 Expressive + Google Gemini/Pixel 流光（Aurora Glow）** 视觉语言，内置桌面与锁屏小组件，支持免签编译输出未签名 `.ipa` 供企业证书自签安装。

## 主要功能

- **实时总输出流光卡片**：实时显示总功率（随负载动态调节流光强度，iOS 18 使用原生 `MeshGradient`，iOS 17 平滑降级动态极光渐变）、四口功率占比条、今日输出 Wh / 均功 / 充电次数。
- **四口监控与控制（USB-C1 / C2 / C3 / USB-A）**：实时查看每口功率、电压、电流、快充协议（PD / PPS / UFCS / SCP）与倒计时/限额标签，支持一键开关端口。
- **单口高级控制弹窗**：点击任意端口卡片设置 **定时断电（0~360 分钟快捷胶囊 + 滑块）**、**充电量限额自动断电（Wh + 仅本次/长期有效）** 以及 **快充协议开关**。
- **总功率历史曲线**：原生 Swift Charts 渐变面积折线图，支持 `30分 / 1时 / 2时` 切换。
- **充电场景与设备设置**：四档场景模式（AI 智能 / 数码生态 / 单口优先 / 均衡模式）、息屏时间、空闲息屏、屏幕方向锁、USB-A 小电流模式与蓝牙重连。
- **桌面与锁屏小组件（WidgetKit）**：
  - **小号桌面组件**：总功率 + 主活跃端口协议 + 今日累计 Wh + 一键刷新按钮。
  - **中号桌面组件**：左侧总功率 + 右侧四口实时瓦数，**直接在桌面点击端口即可开关通断**。
  - **锁屏矩形 / 圆形组件**：锁屏一眼查看实时功率。
  - **企业证书零权限兼容**：不依赖 App Group 权限，小组件通过 iOS 17+ `AppIntentConfiguration` 默认直连 `http://192.168.8.219:18199`，长按小组件点击「编辑小组件」即可修改地址（支持局域网 IP 或 Tailscale IP）。

## 云端编译未签名 IPA（GitHub Actions）

无需本地 Mac，将本仓库推送到任意 GitHub 仓库（公开或私有均可，GitHub 免费账号每月含 macOS Actions 分钟数）：

```bash
git remote add origin https://github.com/<你的用户名>/CuktechPulse-iOS.git
git push -u origin main
```

1. 打开仓库页面的 **Actions** 标签，等待 **Build Unsigned iOS IPA** 运行完成（约 2~3 分钟）。
2. 在构建详情页底部 **Artifacts** 下载 **`CuktechPulse-unsigned-ipa`**，解压得到 `CuktechPulse-unsigned.ipa`。
3. 如需生成 Release，可推送标签：`git tag v1.0.0 && git push origin v1.0.0`。

## 企业证书自签安装说明

`CuktechPulse-unsigned.ipa` 内已完整打包主程序 `CuktechPulse.app` 与小组件扩展 `PlugIns/CuktechWidgetExtension.appex`，且不含受限 Entitlements（无 App Groups / Push / Associated Domains）。

使用 **轻松签 / 全能签 / 魔改签名工具 / zsign / Sideloadly** 自签时：
1. 若使用**通配符企业描述文件（Wildcard Enterprise Profile）**，签名工具会自动为 App 与小组件扩展分配匹配的子 Bundle ID（如 `com.yourcompany.cuktech` 与 `com.yourcompany.cuktech.widget`），**务必勾选保留/同时签名插件（PlugIns / Extensions）**，切勿删除小组件扩展。
2. 首次打开 App 时，如系统弹出**「查找并连接到本地网络上的设备」**权限弹窗，请选择 **允许**。
3. 如需在外出时通过 Tailscale 远程查看，打开右上角设置输入电脑的 Tailscale IP（如 `http://100.x.x.x:18199`），并长按桌面小组件 ->「编辑小组件」同步修改地址。
