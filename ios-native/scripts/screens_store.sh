#!/bin/bash
# 倉庫與日記改成六種物資（12-29，LL 規格 4.2）的截圖清單，screens.sh 讀進去接在後面。
# 資料是 make_store.py 造的（store-*）：最近幾趟一趟帶回兩種
# shellcheck disable=SC2034
store_shots=(
  # 倉庫六種：一種夠了、另一種還差；深色、最大字級；兩種都夠；選了不釘
  "291-store-short       store-short  rack  stats      light"
  "291b-store-huge       store-short  rack  stats      light"
  "291c-store-ready      store-ready  rack  stats-end  light"
  "291d-store-off        store-off    rack  stats-end  light"
  "291e-store-end        store-short  rack  stats-end  light"
  "292-store-dark        store-short  rack  stats-end  dark"
  # 日記一趟兩種
  "298-diary-two         store-short  rack  day        light"
  "298b-diary-two-dark   store-short  rack  day        dark"
  "298c-diary-two-huge   store-short  rack  day        light"
  "298d-diary-month      store-short  rack  month      light"
)
