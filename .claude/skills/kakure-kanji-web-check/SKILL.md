---
name: kakure-kanji-web-check
description: かくれ漢字の画面や演出を変えたあと、Web 版をビルドして iPhone 相当の画面とタッチ操作で実際に動かし、スクリーンショットで確かめる手順。画面・見た目・演出・タップ判定を変えたとき、PR を出す前、ユーザーが「スマホで動かない」「見え方がおかしい」と言ったときに使う。
---

# かくれ漢字：スマホ幅での動作確認

Flutter の Web 版は画面を canvas に描くので、HTML の要素（セレクタ）では操作できない。
**座標でタップして、スクリーンショットで確かめる。**

## 1. 準備（新しいクラウド環境では毎回）

Flutter が無ければ入れる（バージョンは `.github/workflows/kakure_kanji.yml` の `FLUTTER_VERSION` に合わせる）:

```bash
cd /opt && curl -sSfL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_<版>-stable.tar.xz -o f.tar.xz && tar xf f.tar.xz && rm f.tar.xz
git config --global --add safe.directory /opt/flutter
```

Playwright と Chromium は最初から入っている（`require('playwright')` がそのまま使える）。

## 2. ビルドして公開と同じパスで配信する

```bash
cd kakure_kanji && /opt/flutter/bin/flutter build web --release --base-href /YUTAKA/
SITE=<スクラッチパッド>/site && rm -rf $SITE && mkdir -p $SITE && cp -r build/web $SITE/YUTAKA
(cd $SITE && nohup python3 -m http.server 8765 >/dev/null 2>&1 &)
```

本番は https://deniro1043-hub.github.io/YUTAKA/ 。`--base-href /YUTAKA/` を付けないと本番と同じ動きにならない。
終わったら `pkill -f "http.server 8765"`。

## 3. iPhone 相当で開いて操作する

```js
const { chromium, devices } = require('playwright');
const b = await chromium.launch();
const p = await (await b.newContext({ ...devices['iPhone 13'] })).newPage();
p.on('pageerror', e => console.log('ERR', e.message));
await p.goto('http://localhost:8765/YUTAKA/#/grades/1/26862'); // 森の問題画面
await p.waitForTimeout(7000);          // Flutter の起動待ち（短いと白い画面になる）
await p.touchscreen.tap(x, y);          // タップは touchscreen を使う
await p.screenshot({ path: '.../shot.png' });
```

- 画面への直接リンク: `#/`（ホーム）、`#/grades`、`#/grades/1`、`#/grades/1/<10進コードポイント>`、`#/dictionary`
- iPhone 13 の画面は 390×664（CSS ピクセル）。スクリーンショットは3倍（1170×1992）で出る。
  **スクリーンショット上の位置 ÷ 3 = タップする座標。**
- 問題画面の字の台紙は、だいたい左上 (16, 127)・幅 358。字形座標 (gx, gy)（0〜1024）をタップするときは
  `x = 16 + gx * 358 / 1024`、`y = 127 + gy * 358 / 1024`。台紙の位置は画面の作りで変わるので、
  最初に1枚スクリーンショットを撮って確かめる。
- 画の中心線（タップすべき場所）は `assets/animcjk/<コード>.svg` の `clip-path` 付き path の `d` に書いてある。

## 4. 確かめること

- エラーが出ていない（`pageerror` が空）
- 文字がはみ出していない（ボタンの文字、発見リストの枠が1列に収まるか）
- 画のタップで選ばれる（朱色）→「けってい」→ 正解なら金色に光る → 全部見つけるとクリアの演出
- 演出は時間で変わるので、タップ直後・約1.5秒後・約3秒後の3枚を撮る

## 5. 注意

- ヘッドレスのブラウザは遅いので、演出のタイミングは実機よりずれる。時間の厳密な確認はウィジェットテストで行う。
- iPhone のブラウザは振動しない。振動は確かめられない。
- 確認したことは PR の「確認したこと」に書く。ユーザーに見せるスクリーンショットは2倍以上の解像度で。
