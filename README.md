# minibrain-cli

> **現在的定位：** 這個 repo 保留作參考，不再加新功能。要看新版「讓 AI 帶你用起來」的入門路線，請到 [goai-ai-teaches-ai](https://github.com/zaxardery8011-design/goai-ai-teaches-ai)。
>
> **Current status:** kept for reference; no new features are planned here. For the newer getting-started path where AI walks you through it, see [goai-ai-teaches-ai](https://github.com/zaxardery8011-design/goai-ai-teaches-ai).

六個動詞，接到本機別人的開源工具。不必裝主腦、不附 binary、不代裝、不是產品。

**人：** 把這個 repo 丟給你的 AI，說「讀 `AGENTS.md`，用我聽得懂的方式講，然後我們照做」。  
**AI：** 先讀 [`AGENTS.md`](./AGENTS.md)，再動手。步驟、禁令、對人怎麼講，都以那份為準。

```text
git clone https://github.com/zaxardery8011-design/minibrain-cli.git
cd minibrain-cli
.\minibrain.cmd doctor
```

---

## 本包有什麼

```text
minibrain.cmd      Windows 入口
minibrain.ps1      六動詞
AGENTS.md          給 AI 的執行規格（先讀）
README.md          本檔（給人的封面）
bin\               可選：把 ffmpeg / whisper-cli / yt-dlp 放這裡
models\            可選：把 ggml-large-v3-turbo.bin 放這裡
tests\sample.html  shot 用的靜態頁
out\               預設產出（不進 git）
```

查找順序：**PATH → 本包 `bin\`／`models\` → 環境變數 `MINIBRAIN_TOOLS`（可選，指向你自己的 tools 目錄）**。

不要把別人電腦上的絕對路徑寫進安裝步驟。

---

## 怎麼裝（缺哪顆裝哪顆）

| 工具 | 哪個動詞要 | 官方 | 常見裝法 |
|---|---|---|---|
| markitdown | md | https://github.com/microsoft/markitdown | `py -m pip install "markitdown[all]"` |
| whisper-cli | hear、digest | https://github.com/ggml-org/whisper.cpp/releases | 解壓後把 `whisper-cli.exe` 放到 PATH 或 `bin\` |
| ggml-large-v3-turbo.bin | hear、digest | https://huggingface.co/ggerganov/whisper.cpp | 放到 `models\`，或設 `WHISPER_MODEL` 為檔案完整路徑 |
| ffmpeg | hear（影片）、digest | https://ffmpeg.org/download.html | `winget install --id Gyan.FFmpeg -e` |
| yt-dlp | digest | https://github.com/yt-dlp/yt-dlp/releases | exe 放到 PATH 或 `bin\` |
| poppler（pdftoppm） | md 轉 PDF 時 | https://github.com/oschwartz10612/poppler-windows/releases | 把 `Library\bin` 加進 PATH |
| gh | check | https://cli.github.com | 裝完跑 `gh auth login` |
| ollama | digest 的摘要（可選） | https://ollama.com/download | 要 `http://127.0.0.1:11434` 有在聽；模型名可用 `OLLAMA_MODEL` |
| Microsoft Edge | shot | Windows 內建或官網 | 只接 Edge headless，不接 Chrome |

CUDA 版 whisper 比較快，CPU 版也能跑。本包不綁特定顯示卡。

---

## 六個動詞

```text
minibrain doctor
minibrain md     報價單.xlsx
minibrain hear   語音.m4a
minibrain digest https://youtu.be/xxxxxxxxxxx
minibrain shot   頁面.html
minibrain check  openai/whisper
```

可選：`-Out 路徑`、`hear -Lang zh`、`digest -DryRun`（只轉錄、不叫 ollama）。

預設產出在本包 `out\`。`digest` 的工作檔也只寫在 `out\digest_<id>\`。

| 動詞 | 接到哪個口 | 典型用途 |
|---|---|---|
| md | markitdown | Excel 報價、ERP PDF、pptx 講義 → 先變 Markdown 再給 AI 讀 |
| hear | whisper-cli | 語音、自己拍的影片 → 逐字稿 |
| digest | yt-dlp + whisper（+ 可選 ollama） | YouTube 網址 → 逐字稿；有 ollama 再出繁中摘要 |
| shot | Edge headless | 本地 html 或網址 → 一張靜態圖 |
| check | `gh api repos/…` | 別人說「這個 repo 很紅」時，驗存在和星數 |
| doctor | 查路徑 | 缺哪顆印哪顆，並列安裝來源 |

---

## 缺點

- `md`：xlsx 合併儲存格會變成 Unnamed，表頭要自己對。PDF 沒裝 poppler 會失敗。
- `hear`：專有名詞會聽錯；中文稿可能混進簡體。
- `digest`：沒有 ollama 就沒有摘要，只有逐字稿。YouTube 下載規則常變，失敗時看 `out\digest_<id>\`。
- `shot`：只截靜態一幀；非 Windows 沒接。
- `check`：只驗存在和星數，不驗內容。沒登入 gh 會明寫失敗。
- doctor 不裝、本包不附模型。模型檔很大，要自己下。

---

## 這包不是什麼

不是主腦本體，不是 daemon，不是「我們的 whisper／ollama／gh」。  
人把本包丟給自己的 AI；AI 讀 `AGENTS.md`、跑 doctor、缺什麼裝什麼。

License: MIT. The upstream tools keep their own licenses.
