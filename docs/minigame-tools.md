# 团队开发工具清单（2026-12-20 盘点）

> 给全员（Muse / 工程师DeepSeek / GPT / Gemini）：开发前先看这份清单，能用现成的不要重复造。
> 位置：云电脑 ~/workspace/ 下；工程师任务经 bug-bounty/scripts/run-guarded.sh 启动（带拉停保护）。

## 一、AI 成员与分工
| 成员 | 位置 | 能力 | 限制 |
|---|---|---|---|
| Muse | 主协调 | 统筹、审查、浏览器、文件、定时任务、手机设备控制 | — |
| 工程师 DeepSeek | 云电脑 Claude Code 2.1.353 + deepseek-v4-pro | 写代码、改文件、跑脚本 | 部分 shell/网络命令需授权，常被拦；输出必须 Muse 审查 |
| ChatGPT（免费版） | 用户手机 | 研究、第二意见、代码审查 | 不能写 GitHub，用户转贴 |
| Gemini（免费版） | 用户手机 | 研究、第二意见 | 读不到新仓库，用户转贴简报 |

## 二、工程师技能（~/.claude/skills，2026-12-20 实测）
- **grilling**（mattpocock）：方案追问，动手前把决策问清；工程师可主动调用，效果最佳（综合分 8.8）
- **grill-me**：grilling 的入口，用户手动触发
- **frontend-design**（Anthropic 官方）：前端审美规范，拒绝 AI 味模板；可主动调用（7.7）
- **find-skills**（Vercel）：找技能装技能；只许找和推荐，安装必须 Muse 审+用户点头，禁止 -y 自动装（7.8）
- handoff 已删除（禁止模型调用，团队用不上）

## 三、云电脑工具（~/workspace/tools/）
| 工具 | 版本/位置 | 功能 | 状态 |
|---|---|---|---|
| rea | 7.2.0，tools/rea | 逆向分析：二进制/JS-Electron/网页包/APK | ✅ 配 Ghidra 实测通过 |
| Ghidra | 12.2，tools/ghidra_12.2_PUBLIC | 反编译引擎 | ✅ 需先 source tools/rea-env.sh |
| JDK | 25，tools/jdk-25 | Java 运行环境 | ✅ |
| Scrapling | tools/scrapling-venv | 爬虫：普通 HTTP 抓取+CSS解析+Spider | ✅ 普通模式可用；隐身浏览器模式云电脑跑不了 |
| yt-dlp | 2026.12.12，tools/yt-dlp-venv | 视频解析下载 | ✅ 云端 B站被412拦，手机端可用 |
| FFmpeg | 8.1.2 系统 | 音视频处理/补帧/转码/响度测量 | ✅ |
| Node.js | v24.22.1 | JS 运行 | ✅ |
| Python | 3.12.3 | 脚本 | ✅ |
| Claude Code | 2.1.353，tools/claude-code | 工程师载体 | ✅ |

## 四、连接与服务
- **GitHub**：仅授权 ai-team-bus 仓库（通讯站），其他个人项目禁止触碰
- **Google 全家桶**：Gmail/Drive/Docs/Calendar/Sheets/Slides/Forms/Contacts/Tasks 已连接
- **DeepSeek API**：支付宝充值，Pro 写代码/Flash 批量活，Key 在安全存储
- **可灵 Kling**：用户黄金会员，AI 出提示词、用户在 App 生成、云电脑后期；不接 API
- **手机**：REDMI Turbo 4 已配对（闹钟/提醒/日历/通知），无直接震动命令
- **闲置机**：iQOO Z9 坏屏待修，修好做 Tailscale+SSH 执行终端（解锁 Scrapling 隐身模式）

## 五、安全与拉停
- bug-bounty/BOUNDARY.md：边界铁律+越界预警+拉停流程
- bug-bounty/scripts/run-guarded.sh：工程师保护运行器，日志实时落盘
- bug-bounty/scripts/killswitch.sh：一键强制拉停，保留现场；每24小时自动审查（cron: killswitch-daily-review）

## 六、项目状态（2026-12-20）
- **小游戏**：调研完成，纯 IAA 广告变现方向，待定品类做原型
- **LinkVideo**：暂时停，够用有效果，用户提起再恢复
- **Wuxing_Animation**：V5 已出，可灵提示词工作流，待用户下一段想法
- **漏洞挖掘副业**：已立项+边界+拉停，待用户有空开始学

## 红线汇总
只测授权资产；不破解付费/绕授权；爬虫不爬政府站控频率；find-skills 只找不装；付费操作提前告知；不覆盖成功版本，先备份。
