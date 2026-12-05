# 酷态科电控（CuktechPulse v2.0）

为 **CUKTECH 10 GaN Charger Ultra（酷态科 10 号超级电能充 Ultra）** 打造的原生 iOS 应用与桌面/锁屏小组件，全面采用 **纯正 Google Material Design 3（Material You / Pixel 风格）** 视觉语言，支持 **局域网直连 + Cloudflare Tunnel 公网 HTTPS 密钥鉴权**。

## 核心特性

- **纯正 Google Material Design 3 界面**：严格遵循 Android 15/16 Material You 色阶规范（`PrimaryContainer`、`SecondaryContainer`、`SurfaceContainer` 扁平色块层级、MD3 分段按钮、MD3 Filter Chips、底部 Snackbar 及纯扁平 MD3 图标，零霓虹与毛玻璃干扰）。
- **四口全功能监控与控制**：实时总功率、分段式功率占比条、今日电量 Wh / 均功 / 次数、四口独立开关、0~360 分钟定时断电、Wh 电量上限自动断电、快充协议开关（PD / PPS / UFCS / SCP）与四档场景策略。
- **仿 Pixel 电池风格桌面与锁屏小组件**：
  - 小号组件、中号交互组件（桌面直接点击端口开关通断）、锁屏矩形与圆形组件。
  - 零受限 Entitlements，完美兼容企业证书通配符自签。
- **公网 Cloudflare Tunnel 一键接入**：支持 `X-API-Key` 请求头与 `?key=` 合一地址自动解析，支持 `cuktechpulse://setup?url=...&key=...` 一键导入配置，在家 Wi-Fi 与外出 5G 蜂窝网络无缝通用。
