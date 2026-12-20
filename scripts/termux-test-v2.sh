#!/usr/bin/env bash
# ============================================================
# Termux 下 B 站 yt-dlp 解析/下载自测脚本（V2）
#
# 用法（在 Termux 里粘贴运行）：
#   cat > termux-test-v2.sh << 'EOF'
#   （粘贴本文件全部内容）
#   EOF
#   bash termux-test-v2.sh
#
# V2 相对 V1（scripts/termux-test.sh）的改动：
#   1) 不使用 eval：改用函数 + 数组方式传参运行命令；
#   2) yt-dlp 安装到独立虚拟环境 ~/linkvideo-termux-test/venv，
#      不污染 Termux 共享 Python 环境；pkg 只在缺 python/ffmpeg
#      时安装，并明确提示会修改共享环境；
#   3) 每步检查退出码，解析失败自动跳过下载并在报告中明确标注，
#      单步失败不导致脚本整体崩溃；
#   4) 下载后验证：文件存在、大小 > 0、ffprobe 验证时长与编码；
#   5) 独立目录测试，输出文件名带时间戳并检查存在，不覆盖已成功文件；
#   6) 报告保留「复制以下内容回帖 / 复制以上内容回帖」标记。
# ============================================================

URL="https://www.bilibili.com/video/BV1FkCwzvEVt"
TEST_DIR="$HOME/linkvideo-termux-test"
VENV_DIR="$TEST_DIR/venv"
REPORT="$TEST_DIR/termux-test-v2-report.txt"

# 全局状态（初值）
PYTHON_CMD=""   # 系统 python（用于建 venv）
YTDLP=""        # venv 内的 yt-dlp 可执行文件
PARSE_OK=0
DOWNLOAD_OK=0
VERIFY_OK=0
OUT_BASE=""
OUT_FILE=""

# ------------------------------------------------------------
# 工具函数
# ------------------------------------------------------------

# 打印步骤标题：屏幕 + 报告
step_header() {
  local title="$1"
  local sep="==================== ${title} ===================="
  echo ""
  echo "${sep}"
  { echo ""; echo "${sep}"; } >> "$REPORT"
}

# 运行一条「数组形式」的命令：屏幕显示 + 追加报告 + 记录退出码
# 用法：run_step "标题" 命令 参数1 参数2 ...
# 返回：命令的退出码
run_step() {
  local title="$1"; shift
  step_header "$title"

  # 打印将要执行的命令（数组展开，仅供参考）
  local cmdline="" a
  for a in "$@"; do
    cmdline="${cmdline}${cmdline:+ }${a}"
  done
  echo "\$ ${cmdline}" | tee -a "$REPORT"

  "$@" 2>&1 | tee -a "$REPORT"
  local rc=${PIPESTATUS[0]}

  local tag="[退出码: ${rc}]"
  if [ "${rc}" -eq 0 ]; then tag="${tag} [通过]"; else tag="${tag} [失败]"; fi
  echo "${tag}"
  echo "${tag}" >> "$REPORT"
  return "${rc}"
}

# 找到系统可用的 python（python 或 python3），打印其路径；没有则输出空
find_python() {
  if command -v python >/dev/null 2>&1; then
    command -v python
  elif command -v python3 >/dev/null 2>&1; then
    command -v python3
  fi
}

# 生成带时间戳、且不与现有文件冲突的输出前缀
make_out_base() {
  local ts base cand n
  ts="$(date +%Y%m%d_%H%M%S)"
  base="test_segment_${ts}"
  cand="$base"
  n=0
  while compgen -G "${cand}.*" >/dev/null 2>&1; do
    n=$((n + 1))
    cand="${base}_${n}"
  done
  echo "$cand"
}

# 找到本次下载实际生成的媒体文件；找不到则返回非 0
find_output_file() {
  local base="$1" f
  # 优先：合并成品（排除 .part/.ytdl/带 .f 的中间文件）
  for f in "$base".*; do
    [ -e "$f" ] || continue
    case "$f" in
      *.part|*.ytdl|"$base".f*) continue ;;
      *) printf '%s\n' "$f"; return 0 ;;
    esac
  done
  # 退回：任意存在的非临时文件（可能是未合并的单流）
  for f in "$base".*; do
    [ -e "$f" ] || continue
    case "$f" in *.part|*.ytdl) continue ;; esac
    printf '%s\n' "$f"; return 0
  done
  return 1
}

# 列出本次下载目录下匹配前缀的文件（供报告记录）
list_output_files() {
  local base="$1"
  ls -lh "$base".* 2>/dev/null || echo "[没有匹配 ${base}.* 的文件]"
}

# ------------------------------------------------------------
# 各步骤
# ------------------------------------------------------------

setup_deps() {
  PYTHON_CMD="$(find_python)"

  local need_pkg=0 missing=""
  if [ -z "$PYTHON_CMD" ]; then
    need_pkg=1
    missing="python"
  fi
  if ! command -v ffmpeg >/dev/null 2>&1; then
    need_pkg=1
    missing="${missing}${missing:+, }ffmpeg"
  fi
  if ! command -v ffprobe >/dev/null 2>&1; then
    need_pkg=1
    missing="${missing}${missing:+, }ffprobe"
  fi

  if [ "$need_pkg" -eq 0 ]; then
    step_header "1. 依赖检查：python 与 ffmpeg 已就绪，跳过 pkg 安装"
    {
      echo "python 位置：$(command -v "$PYTHON_CMD")"
      echo "ffmpeg 位置：$(command -v ffmpeg)"
      echo "ffprobe 位置：$(command -v ffprobe)"
      echo "[退出码: 0] [通过]"
    } | tee -a "$REPORT"
    return
  fi

  step_header "1. 检测到缺少依赖：${missing}，将用 pkg 安装"
  {
    echo "⚠️  注意：pkg install 会修改 Termux 共享环境（全局安装 python/ffmpeg）。"
    echo "    本次测试用的 yt-dlp 会装进独立虚拟环境 ${VENV_DIR}，不污染共享 Python 环境。"
  } | tee -a "$REPORT"

  run_step "1a. 更新包列表（pkg update）" pkg update -y
  run_step "1b. 安装 python 与 ffmpeg（pkg install）" pkg install -y python ffmpeg

  PYTHON_CMD="$(find_python)"
  if [ -z "$PYTHON_CMD" ]; then
    echo "[严重] pkg 安装后仍未找到 python，后续 venv/yt-dlp 步骤将跳过。" | tee -a "$REPORT"
  fi
  if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
    echo "[严重] pkg 安装后仍缺 ffmpeg/ffprobe，下载后无法用 ffprobe 验证。" | tee -a "$REPORT"
  fi
}

setup_venv() {
  if [ -z "$PYTHON_CMD" ]; then
    step_header "2. 虚拟环境：跳过（未找到 python）"
    echo "[跳过] 缺少 python，无法创建 venv，后续 yt-dlp 相关步骤全部跳过。" | tee -a "$REPORT"
    return
  fi

  if [ ! -x "$VENV_DIR/bin/python" ]; then
    {
      echo "venv 目录：${VENV_DIR}"
      echo "说明：yt-dlp 只装在这里，不动 Termux 共享 Python 环境。"
    } | tee -a "$REPORT"
    run_step "2a. 创建独立 Python 虚拟环境" "$PYTHON_CMD" -m venv "$VENV_DIR"
    if [ $? -ne 0 ]; then
      {
        echo "[失败] venv 创建失败，后续 yt-dlp 步骤跳过。"
        echo "提示：Termux 若缺 venv 模块，可先 pkg install -y python 后重试；"
        echo "     也可把本步整段输出贴回，让云电脑侧判断。"
      } | tee -a "$REPORT"
      return
    fi
  else
    step_header "2a. 虚拟环境已存在，复用"
    echo "venv 目录：${VENV_DIR}（已存在）" | tee -a "$REPORT"
  fi

  run_step "2b. 确认 venv 内 pip 可用" "$VENV_DIR/bin/python" -m pip --version
  if [ $? -ne 0 ]; then
    run_step "2b2. 尝试 ensurepip 修复" "$VENV_DIR/bin/python" -m ensurepip --upgrade
    run_step "2b3. 再次确认 pip" "$VENV_DIR/bin/python" -m pip --version
  fi

  run_step "2c. 在 venv 内安装/更新 yt-dlp" "$VENV_DIR/bin/python" -m pip install -U yt-dlp
  if [ $? -ne 0 ]; then
    echo "[失败] yt-dlp 安装失败，后续解析/下载步骤跳过。" | tee -a "$REPORT"
    return
  fi

  YTDLP="$VENV_DIR/bin/yt-dlp"
  if [ ! -x "$YTDLP" ]; then
    echo "[失败] 未找到 ${YTDLP}，后续解析/下载步骤跳过。" | tee -a "$REPORT"
    YTDLP=""
  fi
}

show_versions() {
  if [ -n "$YTDLP" ]; then
    run_step "3a. yt-dlp 版本（venv 内）" "$YTDLP" --version
  else
    step_header "3a. yt-dlp 版本：跳过（未安装）"
    echo "[跳过] yt-dlp 不可用。" | tee -a "$REPORT"
  fi

  if command -v ffmpeg >/dev/null 2>&1; then
    run_step "3b. ffmpeg 版本" ffmpeg -version
  else
    step_header "3b. ffmpeg 版本：跳过（未安装）"
    echo "[跳过] ffmpeg 不可用。" | tee -a "$REPORT"
  fi

  if [ -n "$PYTHON_CMD" ]; then
    run_step "3c. 系统 python 版本" "$PYTHON_CMD" --version
  fi

  if [ -x "$VENV_DIR/bin/python" ]; then
    run_step "3d. venv python 版本" "$VENV_DIR/bin/python" --version
  fi
}

do_parse() {
  if [ -z "$YTDLP" ]; then
    step_header "4. 解析：跳过（yt-dlp 不可用）"
    echo "[跳过] yt-dlp 不可用，解析与下载均跳过。" | tee -a "$REPORT"
    return
  fi

  run_step "4a. 解析标题/时长（不下载）" \
    "$YTDLP" --print "标题: %(title)s" --print "时长(秒): %(duration)s" "$URL"
  local rc1=$?

  run_step "4b. 列清晰度（不下载）" "$YTDLP" -F "$URL"
  local rc2=$?

  if [ "$rc1" -ne 0 ] || [ "$rc2" -ne 0 ]; then
    PARSE_OK=0
    step_header "4c. 解析结论"
    {
      echo "[解析失败] 标题/时长解析退出码=${rc1}，清晰度列表退出码=${rc2}"
      echo "→ 按计划跳过下载；请把 4a/4b 的整段输出贴回。"
    } | tee -a "$REPORT"
  else
    PARSE_OK=1
    step_header "4c. 解析结论"
    echo "[解析成功] 标题/时长与清晰度列表均正常，继续下载测试。" | tee -a "$REPORT"
  fi
}

do_download() {
  if [ "$PARSE_OK" -ne 1 ]; then
    step_header "5. 下载：跳过"
    echo "[跳过] 解析未成功，按计划跳过下载，避免无效请求。" | tee -a "$REPORT"
    return
  fi

  OUT_BASE="$(make_out_base)"
  echo "输出文件前缀：${OUT_BASE}（带时间戳，且已检查不存在同名文件，不会覆盖旧文件）" | tee -a "$REPORT"

  run_step "5a. 下载最小清晰度前 30 秒" \
    "$YTDLP" -f "wv[height<=360]+wa/b[height<=360]/w" \
    --download-sections "*0-30" \
    -o "${OUT_BASE}.%(ext)s" "$URL"
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    DOWNLOAD_OK=0
    echo "[下载失败] 退出码=${rc}，请整段贴回本步输出。" | tee -a "$REPORT"
    return
  fi

  OUT_FILE="$(find_output_file "$OUT_BASE")"
  if [ -z "$OUT_FILE" ]; then
    DOWNLOAD_OK=0
    echo "[下载失败] 未找到 ${OUT_BASE}.* 的输出文件。" | tee -a "$REPORT"
    return
  fi

  DOWNLOAD_OK=1
  echo "[下载成功] 生成文件：${OUT_FILE}" | tee -a "$REPORT"
  run_step "5b. 下载目录文件列表" list_output_files "$OUT_BASE"
}

do_verify() {
  if [ "$DOWNLOAD_OK" -ne 1 ] || [ -z "$OUT_FILE" ]; then
    step_header "6. 下载后验证：跳过"
    echo "[跳过] 没有成功下载的文件可验证。" | tee -a "$REPORT"
    return
  fi

  step_header "6. 下载后文件验证"
  local ok=1 f="$OUT_FILE" size dur

  # 存在性
  if [ -f "$f" ]; then
    echo "[存在] 是：${f}" | tee -a "$REPORT"
  else
    echo "[存在] 否：${f} 不存在" | tee -a "$REPORT"
    ok=0
  fi

  # 大小 > 0
  size="$(wc -c < "$f" 2>/dev/null)"
  size="${size//[!0-9]/}"
  if [ -n "$size" ] && [ "$size" -gt 0 ]; then
    echo "[大小] ${size} 字节（> 0，通过）" | tee -a "$REPORT"
  else
    echo "[大小] ${size:-未知} 字节（未通过：应 > 0）" | tee -a "$REPORT"
    ok=0
  fi

  # ffprobe 时长与编码
  if command -v ffprobe >/dev/null 2>&1; then
    dur="$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$f" 2>&1)"
    if [ -n "$dur" ] \
       && printf '%s' "$dur" | grep -Eq '^[0-9]+(\.[0-9]+)?$' \
       && awk -v d="$dur" 'BEGIN{exit !(d>0)}'; then
      echo "[ffprobe 时长] ${dur} 秒（> 0，通过）" | tee -a "$REPORT"
    else
      echo "[ffprobe 时长] ${dur:-空}（未通过：应为正数）" | tee -a "$REPORT"
      ok=0
    fi

    echo "[ffprobe 编码流]" | tee -a "$REPORT"
    ffprobe -v error -show_entries stream=codec_type,codec_name -of csv=p=0 "$f" 2>&1 | tee -a "$REPORT"

    if ffprobe -v error -select_streams v:0 -show_entries stream=codec_type \
       -of default=noprint_wrappers=1:nokey=1 "$f" 2>/dev/null | grep -q video; then
      echo "[视频流] 存在（通过）" | tee -a "$REPORT"
    else
      echo "[视频流] 缺失（未通过）" | tee -a "$REPORT"
      ok=0
    fi
  else
    echo "[ffprobe] 不可用，跳过时长/编码验证（请确认已安装 ffmpeg）。" | tee -a "$REPORT"
    ok=0
  fi

  if [ "$ok" -eq 1 ]; then
    VERIFY_OK=1
    echo "[验证结论] 全部通过 ✅" | tee -a "$REPORT"
  else
    VERIFY_OK=0
    echo "[验证结论] 存在未通过项，详见上面输出。" | tee -a "$REPORT"
  fi
}

summary() {
  step_header "7. 汇总"
  {
    echo "结束时间：$(date '+%Y-%m-%d %H:%M:%S')"
    echo "解析：$([ "$PARSE_OK" -eq 1 ] && echo 成功 || echo 失败/跳过)"
    echo "下载：$([ "$DOWNLOAD_OK" -eq 1 ] && echo "成功（${OUT_FILE}）" || echo 失败/跳过)"
    echo "验证：$([ "$VERIFY_OK" -eq 1 ] && echo 全部通过 || echo 未通过/跳过)"
  } | tee -a "$REPORT"

  echo ""
  echo "========== 复制以下内容回帖（从这里开始） =========="
  cat "$REPORT"
  echo "========== 复制以上内容回帖（到这里结束） =========="
  echo "报告已同时保存到：$REPORT"
}

main() {
  # 环境前置检查：必须在 Termux 里运行
  if ! command -v pkg >/dev/null 2>&1; then
    echo "本脚本需在 Termux 中运行（未检测到 pkg 命令）。" >&2
    exit 1
  fi

  mkdir -p "$TEST_DIR"
  cd "$TEST_DIR" || { echo "无法进入 ${TEST_DIR}" >&2; exit 1; }
  : > "$REPORT"

  {
    echo "===== 开始：$(date '+%Y-%m-%d %H:%M:%S') ====="
    echo "测试视频：${URL}"
    echo "测试目录：${TEST_DIR}"
    echo "脚本版本：V2"
  } >> "$REPORT"
  echo "===== 开始：$(date '+%Y-%m-%d %H:%M:%S') ====="

  setup_deps
  setup_venv
  show_versions
  do_parse
  do_download
  do_verify
  summary
}

main
