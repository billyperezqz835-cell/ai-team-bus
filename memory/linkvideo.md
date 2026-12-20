# LinkVideo V2 上下文

最后更新：2026-12-20

## 项目定位
个人视频链接解析与下载工具。

## 当前已知进度
- 已有部分 Bilibili 下载功能，正在逐步完善。
- 具体项目路径、代码结构和最新运行结果尚未提供给 Muse，接手时需先核对。

## GitHub 公开项目初步筛选（2026-12-20）
- yt-dlp/yt-dlp：通用下载核心，Python，Star 约 216,860，活跃度高。
- ScottSloan/Bili23-Downloader：B 站下载工具，Python，GPL-3.0，Star 约 10,066，未关闭 Issue 17。
- iawia002/lux：Go 下载库/CLI，MIT，Star 约 31,877。
- nilaoda/BBDown：B 站下载器，C#，MIT，Star 约 13,805，安卓/Termux 集成难度可能较高。
初步重点：研究 yt-dlp 与 Bili23-Downloader 的实现方式。

## 云电脑实测（2026-12-20）
- Muse 云电脑已安装 yt-dlp 2026.12.12，Bilibili 相关提取器齐全。
- 通用直链视频下载测试成功（1.08 MiB 示例视频，约 5 秒）。
- 从云电脑用 bilisearch 搜索 B 站超时。
- 2026-12-20 用用户提供的 B 站短链实测：短链可解析出 BV 号，但 yt-dlp 访问 B 站页面被 HTTP 412 拦截（云端 IP 反爬限制），换浏览器 UA 和 Referer 仍被拦截，B 站 API 同样返回错误页。结论：LinkVideo 的 B 站解析/下载大概率需要在用户手机（Termux）或家庭网络环境运行，云电脑更适合其他站点、写代码和做测试。

## 下一步
- 核对 LinkVideo V2 的实际文件、当前功能和最新测试结果。
- 用一个具体 B 站视频链接测试云电脑解析情况。
- 一次处理一个明确问题，逐步测试，不覆盖成功版本。
