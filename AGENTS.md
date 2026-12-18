# AGENTS.md — 給 AI 助理的執行規格

> You are an AI coding assistant. **Read this file first**, then `README.md` only if you need the human-facing wording.
> 這份是給 **AI** 執行的。人類封面在 `README.md`。對人說話時，用對方聽得懂的話講，不要背這份原文。

本包贏過「人自己去裝六個上游工具」的地方，就是你照下面做、再翻譯給人聽。

---

## 這是什麼、不是什麼

`minibrain-cli` 把本機已經有（或即將裝）的**別人的**開源工具接到六個動詞。不是產品，不是主腦，不是 daemon，不是 inbox。

| 動詞 | 接到誰（上游，不是我們做的） |
|---|---|
| `md` | microsoft/markitdown |
| `hear` | ggml-org/whisper.cpp（whisper-cli） |
| `digest` | yt-dlp + whisper-cli（摘要可選 ollama） |
| `shot` | Microsoft Edge headless |
| `check` | GitHub CLI `gh api` |
| `doctor` | 本包自己：查路徑、印缺件來源。**不代裝** |

禁止：把 whisper／ollama／gh／markitdown 講成「我們的工具」或「AIWFF 內建」。  
禁止：為了跑這包去裝 `aiwff-runtime`／`aiwff-mini`。使用者沒要主腦就不要開那些 repo。  
禁止：把作者機器上的絕對路徑（任何 `C:\Users\…`、任何別人的 tools 樹）寫進安裝步驟。

查找順序（`minibrain.ps1` 已實作）：**PATH → 本包 `bin\`／`models\` → 環境變數 `MINIBRAIN_TOOLS`**。可選還有 `WHISPER_MODEL`、`OLLAMA_MODEL`。

---

## 對人怎麼講（動手之前先講一次）

用對方的語言說這三句，再說你要跑 doctor：

1. 這包不裝新的「小主腦」。它只把你電腦上的轉檔／轉錄／截圖／查 GitHub 收成一行命令。
2. 缺的工具是別人開源的，我會照官方來源裝到 PATH，或放到這個資料夾的 `bin\`、`models\`。
3. 每一步我跑完會把畫面結果唸給你聽；沒跑過的不說「好了」。

使用者明顯只想聽說明、不要你改電腦時：只解釋，不要裝。

---

## 標準流程（使用者說「幫我裝／幫我用／照這個做」）

在**本 repo 目錄**執行。Windows 用 `minibrain.cmd`。沒有 `pwsh` 就用 Windows PowerShell，cmd 會自己挑。

1. `minibrain.cmd doctor`  
   讀輸出。`OK` 的不要重裝。`MISSING` 的下一行就是安裝來源——照那行做，不要自己發明套件名。
2. 只裝**接下來要用的動詞**所缺的項。不要一次把表格全裝除非使用者說「全部接好」。
   - 只要轉檔 → markitdown；PDF 再加 poppler  
   - 只要聽語音／影片 → whisper-cli + `models\ggml-large-v3-turbo.bin`；影片再加 ffmpeg  
   - 只要消化 YouTube → 上項 + yt-dlp；要摘要再加 ollama 且 `127.0.0.1:11434` 有在聽  
   - 只要截圖 → Edge（Windows）  
   - 只要驗 repo → gh，然後 `gh auth login`（讓使用者自己登，不要代填 token）
3. 再跑一次 `minibrain.cmd doctor`。要用的項必須是 `OK`。把輸出貼給使用者看，或摘 MISSING／OK 各列。
4. 有網路且 gh 已登入時驗收：`minibrain.cmd check openai/whisper`。失敗就明講 exit 與 stderr，不要改口說成功。
5. 使用者給了檔或網址，再跑對應動詞。產出預設在 `out\`。跑完用 `Test-Path`／讀檔頭／檔案大小確認，再宣稱完成。

macOS／Linux：沒有 `minibrain.cmd`。不要假裝支援 `shot`（只接 Edge）。`minibrain.ps1` 的路徑查找使用 `ProgramFiles` 與 `LOCALAPPDATA`，是 Windows 路徑；其他系統改用 PATH 上的上游執行檔，或請使用者在 Windows 跑。

---

## 使用者一句話對到哪個動詞

| 使用者在說 | 你跑 |
|---|---|
| 這份 Excel／PDF／pptx／docx 先變成能讀的 | `minibrain.cmd md <檔>` |
| 這段語音、這支自己拍的影片轉字 | `minibrain.cmd hear <檔>`（中文可加 `-Lang zh`） |
| 這支 YouTube 在講什麼 | `minibrain.cmd digest <網址>`；沒 ollama 就加 `-DryRun`，只出逐字稿 |
| 這個網頁／html 截一張給我看 | `minibrain.cmd shot <html或url>` |
| 這個 GitHub 是不是真的、幾顆星 | `minibrain.cmd check owner/repo` |
| 我這台缺什麼、裝好了沒 | `minibrain.cmd doctor` |

可選：`-Out 路徑`。`digest` 工作檔只寫 `out\digest_<id>\`，不要寫到系統目錄。

---

## 缺件時用這些來源（與 doctor 印出的一致）

| 缺 | 裝 |
|---|---|
| markitdown | `py -m pip install "markitdown[all]"` |
| whisper-cli | https://github.com/ggml-org/whisper.cpp/releases → exe 放到 PATH 或 `bin\` |
| 模型 | https://huggingface.co/ggerganov/whisper.cpp 的 `ggml-large-v3-turbo.bin` → `models\` 或 `WHISPER_MODEL` |
| ffmpeg | `winget install --id Gyan.FFmpeg -e` 或 https://ffmpeg.org/download.html |
| yt-dlp | https://github.com/yt-dlp/yt-dlp/releases → PATH 或 `bin\` |
| poppler | https://github.com/oschwartz10612/poppler-windows/releases → `Library\bin` 進 PATH |
| gh | https://cli.github.com → `gh auth login` |
| ollama | https://ollama.com/download ；摘要要 API `http://127.0.0.1:11434` |
| Edge | Windows 內建或官網。`shot` 不接 Chrome |

doctor **不裝**。是你裝，或你請使用者裝。裝完必須再 doctor，不能只說「應該好了」。

---

## 鐵律

1. **先跑再講。** 沒有命令輸出就不要說完成、已裝、已轉換。
2. **最小動作。** 不要加套件、抽象、GUI、安裝程式、或「順手接主腦」。這包故意很小。
3. **金鑰只問不編。** `gh auth login` 讓使用者做。不要把 token 寫進 repo 或聊天紀錄當範例真值。
4. **本機約束。** 不要為了「比較簡單」改去呼叫雲端轉寫／雲端 OCR，除非使用者明確要。
5. **缺點照實說。** xlsx 合併儲存格會變 Unnamed；whisper 會聽錯專有名詞；`shot` 只有靜態一幀；`check` 只驗存在和星數。
6. **這份比 README 的步驟優先。** README 是給人的封面。衝突時以本檔的流程與禁令為準。

---

## 做完怎麼回報人

短講：跑了哪句、產出路徑、檔大不大、doctor 還缺什麼。  
引用命令輸出裡的關鍵行，不要用「應該可以」收尾。
