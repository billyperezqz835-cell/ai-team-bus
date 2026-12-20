#!/usr/bin/env bash
# ============================================================
# Termux 下 B 站 yt-dlp 解析/下载自测脚本
#
# 用法（在 Termux 里粘贴运行）：
#   cat > termux-test.sh << 'EOF'
#   （粘贴本文件全部内容）
#   EOF
#   bash termux-test.sh
#
# 说明：
#   - 在独立目录 ~/linkvideo-termux-test 测试，不覆盖 LinkVideo 成功版本
#   - 只测 BV1FkCwzvEVt 一个视频；只下载最小清晰度前 30 秒
#   - 结束后把版本/解析/下载/报错汇总成一段文本，复制回贴即可
# ============================================================

if ! command -v pkg >/dev/null 2>&1; then
  echo "本脚本需在 Termux 中运行（未检测到 pkg 命令）。" >&2
  exit 1
fi

URL="https://www.bilibili.com/video/BV1FkCwzvEVt"
TEST_DIR="$HOME/linkvideo-termux-test"
REPORT="$TEST_DIR/termux-test-report.txt"

mkdir -p "$TEST_DIR"
cd "$TEST_DIR" || exit 1
: > "$REPORT"

# 运行一条命令：屏幕显示 + 追加进报告
run() {
  local title="$1" cmd="$2"
  local sep="==================== $title ===================="
  echo ""
  echo "$sep"
  { echo ""; echo "$sep"; } >> "$REPORT"
  eval "$cmd" 2>&1 | tee -a "$REPORT"
  local rc=${PIPESTATUS[0]}
  echo "[退出码: $rc]"
  echo "[退出码: $rc]" >> "$REPORT"
  return "$rc"
}

{
  echo "===== 开始：$(date '+%Y-%m-%d %H:%M:%S') ====="
  echo "测试视频：$URL"
  echo "测试目录：$TEST_DIR"
} >> "$REPORT"
echo "===== 开始：$(date '+%Y-%m-%d %H:%M:%S') ====="

run "1. 更新包列表" 'pkg update -y'
run "2. 安装 python 与 ffmpeg" 'pkg install -y python ffmpeg'
run "3. 安装/更新 yt-dlp" 'python -m pip install -U yt-dlp'

run "4. yt-dlp 版本" 'yt-dlp --version'
run "5. ffmpeg 版本" 'ffmpeg -version | head -n 1'
run "6. python 版本" 'python --version'

run "7. 解析标题/时长(不下载)" 'yt-dlp --print "标题: %(title)s" --print "时长(秒): %(duration)s" "$URL"'
run "8. 列清晰度(不下载)" 'yt-dlp -F "$URL"'

run "9. 下载最小清晰度前30秒" 'yt-dlp -f "wv[height<=360]+wa/b[height<=360]/w" --download-sections "*0-30" -o "test_segment.%(ext)s" "$URL"'

run "10. 下载结果文件" 'ls -lh test_segment.* 2>/dev/null || echo "[没有生成 test_segment 文件]"'

echo ""
echo "========== 复制以下内容回帖（从这里开始） =========="
cat "$REPORT"
echo "========== 复制以上内容回帖（到这里结束） =========="
echo "报告已同时保存到：$REPORT"
