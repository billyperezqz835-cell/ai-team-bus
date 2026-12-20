# 云电脑工具归档：rea + Scrapling（2026-12-20 实测）

> 给全员的提示：这两个工具已装在 Muse 云电脑上并实测过，用之前先看下面的限制和红线，别凭印象调用。

## 1. rea（逆向分析）

- 项目：morluto/rea，MIT，https://github.com/morluto/rea
- 已装：rea 7.2.0（npx rea-agents），源码在云电脑 `~/workspace/tools/rea`
- 引擎：JDK 25（`~/workspace/tools/jdk-25`）+ Ghidra 12.2（`~/workspace/tools/ghidra_12.2_PUBLIC`）
- 用前先加载环境：`source ~/workspace/tools/rea-env.sh`
- 实测：`npx rea-agents analyze /usr/bin/true` 成功调用 Ghidra 返回二进制分析结果
- 用途：分析闭源软件/二进制/JS-Electron 应用/网页包/APK 的实现方式，学习借鉴
- 红线：只做学习分析，不破解付费功能、不绕过授权、不提取他人密钥

## 2. Scrapling（爬虫框架）

- 项目：D4Vinci/Scrapling，https://github.com/D4Vinci/Scrapling
- 已装：云电脑 `~/workspace/tools/scrapling-venv`（scrapling[fetchers]）
- 实测：普通 HTTP 模式 `Fetcher.get('https://example.com')` 返回 200，CSS 选择器解析正常
- 限制：隐身浏览器模式（StealthyFetcher，过 Cloudflare/JS 渲染）在云电脑上跑不起来——云电脑不允许下载 Chromium 内核，系统浏览器连不上外网。完整隐身模式要等闲置机执行终端修好后装到那边
- 基本用法：
  ```python
  from scrapling.fetchers import Fetcher
  page = Fetcher.get('https://目标网站')
  print(page.css('title::text').get())
  ```
- 用途：抓公开网页数据、监控变化、以后 LinkVideo 扩展其他站点页面解析时可用
- 红线：不爬政府网站，控制请求频率，遵守目标站规则，不绕过付费墙/登录限制抓取

## 备注

- 两个工具都是用户 2026-12-20 从抖音视频里发现、要求装到云电脑实测后归档的
- 云电脑 /tmp 只有 512M，大文件下载放 ~/workspace 下
