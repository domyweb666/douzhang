#!/bin/sh
# 把三段拼成 gen.mjs：head.part.mjs ＋ DD gen.mjs 的顏色到點陣數字那一段（72–181 行）＋ body.part.mjs
cd "$(dirname "$0")" && { cat head.part.mjs; sed -n "72,181p" ../DD-介面重新規劃/gen.mjs; cat body.part.mjs; } > gen.mjs
