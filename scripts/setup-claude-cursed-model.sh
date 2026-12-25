#!/usr/bin/env bash
# Build a Claude Code-compatible Ollama alias from the already installed GGUF.
set -euo pipefail

source_model='hf.co/ge525/Qwen3.8-9B-Distill-uncensored-heretic-Q4_K_M-GGUF:latest'
target_model='claude-cursed:qwen38'
cache_root=${XDG_CACHE_HOME:-$HOME/.cache}
mkdir -p "$cache_root"
work_dir=$(mktemp -d "$cache_root/claude-cursed-model-XXXXXXXX")
trap 'rm -f -- "$work_dir/model.gguf" "$work_dir/Modelfile"; rmdir -- "$work_dir"' EXIT

model_file=$(ollama show --modelfile "$source_model" | sed -n 's/^FROM //p' | head -n 1)
[ -f "$model_file" ] || { printf 'Source GGUF not found: %s\n' "$model_file" >&2; exit 1; }

python3 - "$model_file" "$work_dir/model.gguf" <<'PY'
import shutil
import sys

source, target = sys.argv[1:]
old = b"{{- raise_exception('System message must be at the beginning.') }}"
new = b"{{- '<|im_start|>system\\n' + content + '<|im_end|>\\n' }}"
new += b' ' * (len(old) - len(new))
if len(new) != len(old):
    raise SystemExit('The metadata patch must preserve GGUF byte offsets')
with open(source, 'rb') as src:
    header = src.read(64 * 1024 * 1024)
    offset = header.find(old)
    if offset < 0 or header.count(old) != 1:
        raise SystemExit('Expected one strict system-message check in the GGUF header')
    with open(target, 'wb') as dst:
        dst.write(header)
        shutil.copyfileobj(src, dst, 16 * 1024 * 1024)
with open(target, 'r+b') as dst:
    dst.seek(offset)
    dst.write(new)
print('Patched GGUF system-message template; original model is untouched')
PY

printf 'FROM %s\nPARAMETER num_ctx 32768\n' "$work_dir/model.gguf" > "$work_dir/Modelfile"
ollama create "$target_model" -f "$work_dir/Modelfile"
printf 'Ready: %s\n' "$target_model"
