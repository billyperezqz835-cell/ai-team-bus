# Termux 下 B 站 yt-dlp 解析/下载测试说明

最后更新：2026-12-20
负责人：Claude Code（云电脑工程师）

## 目标
在安卓手机 Termux（家庭网络）里，用 yt-dlp 对 B 站视频 `BV1FkCwzvEVt` 做两步测试：
1. **只解析、不下载**：拿到标题、时长、清晰度列表。
2. 解析成功后，**下载最小清晰度的一小段**（前 30 秒）验证下载链路。

背景见 `memory/linkvideo.md`：云电脑 IP 被 B 站 HTTP 412 反爬拦截，手机/家庭网络大概率可用，所以改在 Termux 上验证。

## 先读（重要）
- 本测试在**独立目录** `~/linkvideo-termux-test` 进行，不进入、不覆盖 LinkVideo 已有的成功版本和文件。
- 只测 `BV1FkCwzvEVt` 一个视频，最多下载 30 秒最小清晰度片段，不批量、不大流量。
- 全程免费工具：Termux + yt-dlp + ffmpeg。
- 每一步下方都有「预期输出」和「失败贴回哪段」；贴回报错时请**整段复制**，不要只截一行。
- 建议在家庭 Wi-Fi 下测；公司/校园网或带反爬的代理可能影响结果。

---

## 0. 安装 Termux（已装可跳过）
- 从 **F-Droid** 安装（https://f-droid.org/packages/com.termux/）。不要用 Google Play 的旧版（已停更，可能装不了新版 yt-dlp）。
- 打开 Termux，等初始化完成。
- （可选）`termux-setup-storage` 授权存储；本测试下载到 Termux 内部目录，可不开。

## 1. 建独立测试目录
```bash
mkdir -p ~/linkvideo-termux-test && cd ~/linkvideo-termux-test
```
- 预期输出：无（成功回到提示符）。
- 失败贴回：命令本身的整段报错。

## 2. 更新软件源并安装 python、ffmpeg
```bash
pkg update -y
pkg install -y python ffmpeg
```
- 预期输出：`pkg update` 刷新源列表；`pkg install` 结束时回到提示符，或显示 `... is installed`。`-y` 已自动确认询问。
- 失败贴回：`pkg install` 的整段报错。常见是网络问题，换网络/开代理后重试。
- （可选，想整体升级所有包再跑 `pkg upgrade -y`；本测试不是必需。）

## 3. 安装/更新 yt-dlp
```bash
python -m pip install -U yt-dlp
```
- 预期输出：结尾类似 `Successfully installed yt-dlp-2026.xx.xx`。
- 失败贴回：整段 pip 报错。若提示没有 pip，先 `pkg install -y python-pip` 再重试。
- 备选（Termux 源自带，版本可能偏旧）：`pkg install -y yt-dlp`。若两个都装了，用 `which yt-dlp` 确认走的是 pip 新版。

## 4. 确认版本
```bash
yt-dlp --version
ffmpeg -version | head -n 1
```
- 预期输出：
  - `yt-dlp --version` → 形如 `2026.12.12`（建议 ≥ 2026.11）。
  - `ffmpeg -version | head -n 1` → 形如 `ffmpeg version 6.x.x ...`。
- 失败贴回：哪个命令没有输出版本，就贴哪一段。

## 5. 只解析、不下载（核心）
### 5.1 拿标题与时长
```bash
yt-dlp --print "标题: %(title)s" --print "时长(秒): %(duration)s" \
  "https://www.bilibili.com/video/BV1FkCwzvEVt"
```
- 预期输出（两行，值随视频变化）：
  ```
  标题: <该视频真实标题>
  时长(秒): <整数，例如 754>
  ```
- `--print` 自带「只解析不下载」效果，不会写任何文件。

### 5.2 列清晰度列表
```bash
yt-dlp -F "https://www.bilibili.com/video/BV1FkCwzvEVt"
```
- 预期输出：先几行 `[bilibili]` 提取日志，然后一张格式表，形如：
  ```
  [info] Available formats for BV1FkCwzvEVt:
  ID    EXT   RESOLUTION FPS │ FILESIZE  TBR PROTO │ VCODEC  VBR ACODEC ABR
  30280 mp4   1080p     30   │ ...
  30216 mp4   360p      30   │ ...
  ...
  ```
  看到有 `360p`（或更低）即达标。`-F` 只列表、不下载。
- 失败贴回：从 `[bilibili] Extracting...` 到最后一行全部贴回。
  - 出现 `HTTP Error 412` / `403`：说明也撞上反爬，贴回整段并注明当时是 Wi-Fi 还是流量。
  - 提示需登录/风控验证：贴回那几行。

## 6. 下载最小清晰度一小段（第 5 步成功后再做）
```bash
yt-dlp \
  -f "wv[height<=360]+wa/b[height<=360]/w" \
  --download-sections "*0-30" \
  -o "test_segment.%(ext)s" \
  "https://www.bilibili.com/video/BV1FkCwzvEVt"
```
- 说明：`wv[height<=360]+wa` 选 360p 及以下的**最低**视频档 + 最低音频档（最小清晰度）；`--download-sections "*0-30"` 只取前 30 秒；`-o` 存到独立目录。
- 预期输出：类似
  ```
  [info] BV...: Downloading 1 format(s): ...
  [download] Destination: test_segment.mp4
  [download]   100% of ...
  ```
  完成后 `ls -lh test_segment.*` 应看到约 1–3 MB 的文件。
- 失败贴回：整段 `[download]` 报错。若报 ffmpeg 相关错误，先回第 4 步确认 ffmpeg 有版本输出。
- 回退方案：若 `--download-sections` 报错，去掉该参数整段下载最小档（文件也不大）验证下载：
  ```bash
  yt-dlp -f "wv[height<=360]+wa/b[height<=360]/w" -o "test_full.%(ext)s" \
    "https://www.bilibili.com/video/BV1FkCwzvEVt"
  ```

## 7. 一键汇总结果（V1 脚本）
> 推荐直接跑第 8 节的 V2 脚本 `scripts/termux-test-v2.sh`；下面这个 `termux-test.sh` 是 V1，功能简单（用 eval、装进共享 pip、下载后不验证）。

把仓库里的 `scripts/termux-test.sh` 完整内容粘贴到 Termux 运行，它会自动跑第 1–6 步，并把版本/解析/下载/报错汇总成一段文本：
```bash
cat > termux-test.sh << 'EOF'
（把 scripts/termux-test.sh 的完整内容原样粘贴到这里）
EOF
bash termux-test.sh
```
运行结束后，复制屏幕上「复制以下内容回帖」到「复制以上内容回帖」之间的整段贴回即可。

---

## 8. V2 脚本（scripts/termux-test-v2.sh，推荐）

按 GPT 审查意见在 V1 基础上重写，改动如下：

- **不用 eval**：改用「函数 + 数组」方式传参运行命令（`run_step "标题" 命令 参数…`），避免字符串拼接/注入风险。
- **独立虚拟环境**：yt-dlp 只装到 `~/linkvideo-termux-test/venv`，不污染 Termux 共享 Python 环境；`pkg` 只在缺少 python/ffmpeg 时安装，并在安装前明确提示「会修改共享环境」。
- **完善错误处理**：每一步记录退出码并标注「通过/失败」；解析失败时自动跳过下载并在报告中明确标注；单步失败不会让整个脚本崩溃，会一直跑到最后的汇总。
- **下载后验证**：检查文件存在、大小 > 0，并用 `ffprobe` 验证时长与编码（视频流是否存在），结果写入报告。
- **不覆盖旧文件**：输出文件名带时间戳（秒级），下载前再检查同名文件是否存在、存在则追加序号；全程在独立目录，不进入、不覆盖 LinkVideo 正式代码与已验证成功的下载文件。
- **报告格式**：保留「复制以下内容回帖 / 复制以上内容回帖」标记，贴回方式不变。

用法（在 Termux 里粘贴运行，与 V1 相同）：
```bash
cat > termux-test-v2.sh << 'EOF'
（把 scripts/termux-test-v2.sh 的完整内容原样粘贴到这里）
EOF
bash termux-test-v2.sh
```
运行结束后，复制两个回帖标记之间的整段贴回即可。

V2 与 V1 的对照速览：

| 项目 | V1 `termux-test.sh` | V2 `termux-test-v2.sh` |
| --- | --- | --- |
| 命令执行 | `eval` 字符串 | 函数 + 数组传参 |
| yt-dlp 安装位置 | 共享 pip（`python -m pip`） | 独立 venv `~/linkvideo-termux-test/venv` |
| pkg 安装 | 无条件安装 | 仅缺依赖时安装，并提示修改共享环境 |
| 错误处理 | 单步失败即可能中断 | 每步记退出码、失败不崩溃、解析失败自动跳过下载 |
| 下载后验证 | 仅 `ls -lh` | 存在 + 大小 > 0 + ffprobe 时长/编码 |
| 防覆盖 | 固定 `test_segment` | 时间戳 + 存在检查，不覆盖旧文件 |

## 失败贴回速查
| 场景 | 贴回内容 |
| --- | --- |
| 安装/更新报错 | 该命令从第一行到最后一行的全部输出 |
| 解析报错（412/403/风控/需登录） | 5.1 或 5.2 的整段输出 + 当时网络（Wi-Fi/流量） |
| 下载报错 | 第 6 步整段输出 |
| 需要更详细定位 | `yt-dlp -v -F "https://www.bilibili.com/video/BV1FkCwzvEVt"` 的完整输出 |
