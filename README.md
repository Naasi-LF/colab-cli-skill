# Colab CLI Skill

`colab` 是給 Codex、Claude Code 和 Google Antigravity 用的 Agent Skill。它涵蓋 Google Colab 遠端工作階段、CPU／GPU／TPU 工作，以及把模型、資料集和 checkpoint 存到 Hugging Face Hub 的流程。技能內容見 [SKILL.md](skills/colab/SKILL.md)。

## 安裝到本機

在 macOS 或 Linux 終端機執行以下指令，一次安裝到三個工具的個人技能目錄。需要 Git 和 Bash，無須 `sudo`。

```bash
git clone https://github.com/Naasi-LF/colab-cli-skill.git && bash colab-cli-skill/install.sh
```

只安裝其中一個工具時，在下載好的倉庫內執行對應的指令。

```bash
bash install.sh --agent codex
bash install.sh --agent claude
bash install.sh --agent antigravity
```

| 工具 | 預設技能位置 | 手動呼叫 |
| --- | --- | --- |
| Codex CLI／App | `~/.agents/skills/colab/SKILL.md` | `$colab` |
| Claude Code | `~/.claude/skills/colab/SKILL.md` | `/colab` |
| Antigravity App／CLI／IDE | `~/.gemini/config/skills/colab/SKILL.md` | `/colab` |

如果 Codex 已在舊的 `${CODEX_HOME:-$HOME/.codex}/skills/colab/` 有一份 skill，安裝器會沿用那個位置，除非新路徑已有 skill。Claude Code 支援自訂的 `CLAUDE_CONFIG_DIR`。裝好後可以開新對話，讓工具刷新技能清單。Antigravity CLI 也可執行 `/skills reload`。參見 [Codex 文件](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills)、[Claude Code 文件](https://code.claude.com/docs/en/skills) 和 [Antigravity 文件](https://antigravity.google/docs/skills/)。

可用 `bash install.sh --home /絕對路徑` 在另一個目錄測試預設的安裝結構。

## 安裝 CLI 和登入

安裝腳本會複製技能文件。要操作 Colab 或 Hugging Face Hub，請先在執行代理的環境安裝所需的 CLI。若已有 `uv`，可以執行下列指令。參見 [Google Colab CLI](https://github.com/googlecolab/google-colab-cli) 和 [Hugging Face Hub](https://huggingface.co/docs/huggingface_hub/en/quick-start)。

```bash
uv tool install google-colab-cli
uv tool install huggingface-hub
colab sessions
hf auth login
```

首次執行 Colab 指令時，請在本機終端依照提示登入 Google 帳號。需要上傳成果到 Hugging Face Hub 時，請使用有目標倉庫寫入權限的帳號。

## 更新

在已下載的倉庫裡拉取更新，然後重新執行安裝器。

```bash
git pull --ff-only && bash install.sh --replace
```

內容相同時會略過。有差異時，`--replace` 會把原本的文件備份到同一目錄下的 `SKILL.md.backup.*`，並在終端顯示備份路徑。安裝器預設保留有差異的版本並提示如何更新。
