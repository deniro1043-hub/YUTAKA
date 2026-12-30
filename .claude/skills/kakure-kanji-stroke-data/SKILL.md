---
name: kakure-kanji-stroke-data
description: かくれ漢字の判定データ（assets/json/grade_N.json）に問題漢字を追加・修正するときの手順。画番号の確認図の作り方、仕様の判定ルールと決定済みの解釈、自動検査の通し方をまとめる。字を増やすとき、「この字も読める」「この部品は違う」と言われたときに使う。
---

# かくれ漢字：判定データの作り方

判定は事前登録データだけで行う（仕様 10.1）。部品ごとに「どの画の組み合わせで成立するか」を
画番号（1始まり・筆順どおり）で登録する。形式は `kakure_kanji/lib/features/judge/puzzle_data.dart` のコメント。

## 1. 字形を用意する

- 問題漢字と、その部品漢字すべての SVG が `kakure_kanji/assets/animcjk/<10進コードポイント>.svg` に必要
  （部品も発見リストに描くため）。
- 取得元: `https://raw.githubusercontent.com/parsimonhi/animCJK/master/svgsJa/<コード>.svg`

## 2. 画番号を図で確かめる（推測で番号を付けない）

テストを一時的に作り、画ごとに色を変えて番号を描いた PNG を出す。中心線の始点に丸、その下に画番号の数だけ棒を描く。

```dart
// kakure_kanji/test/zz_num_test.dart（確認後に必ず消す）
final g = loadTestGlyph('森'); // test/glyph/test_glyphs.dart
for (final s in g.strokes) {
  canvas.drawPath(s.outline, Paint()..color = colors[(s.id - 1) % colors.length]);
  final p = s.medianPoints.first; // ここに丸と番号の印を描く
}
// PictureRecorder → toImage → PNG に保存（tester.runAsync の中で）
```

`flutter test test/zz_num_test.dart` で PNG を作り、目で見て番号を確かめてから登録する。

## 3. 仕様のルール（docs/SPEC.md 11〜17章）

- 実在する漢字のみ・字そのものも正解・画の重複利用は可・同じ部品名は1回・複数箇所はどこでも正解
- 学年制限：その学年以下の配当漢字だけが部品になる
- 一・二・三＝横線の本数／十＝縦1本＋横1本
- 折れ線は 一 でも 丨 でもない／曲線・斜線は採用（月の左払いは縦線扱い）／長すぎる線は不成立
- 同じ画の組み合わせになる部品は片方だけ（17章）

## 4. 決定済みの解釈（docs/SPEC.md「検討済み事項」が正。迷ったらユーザーに聞く）

- 十は縦と横が**交差するときだけ**（土の上の横＋縦は十、下の横＋縦は十ではない）
- 目→口・日、日の上半分→口は不成立（長すぎる線）
- 月には下の横線がないので、月から口・日・目は作れない
- 目の1〜4画は「月」（2026-11-29）
- 水から「小」は不成立（2画目が折れ線。仕様 Ver.1.2 で 14.5 を削除）
- **新しい字で判断に迷う組み合わせは、勝手に決めずにユーザーに確認する**（CLAUDE.md ルール1）。
  決まったら「検討済み事項」に日付つきで追記する。

## 5. 登録して検査する

- `grade_N.json` の `puzzles` に `{kanji, strokeCount, parts:[{name, strokePatterns}]}` を足す
- `cd kakure_kanji && flutter test test/judge/grade_data_test.dart` を通す
  （配当漢字か・学年内か・名前の重複・同じ画の組み合わせの重複・画番号の範囲・SVG の有無を自動検査）
- PR には「確認してほしい組み合わせ」を表にして載せ、ユーザーの返事で直す
