"""画面の文言に使う文字だけのフォントを作る（アプリの容量を小さくするため）。

使い方（kakure_kanji/ で実行）:
  pip install fonttools
  python3 tool/subset_fonts.py <元フォントのフォルダ>
元フォント（Google Fonts, SIL Open Font License 1.1）:
  ShipporiMinchoB1-ExtraBold.ttf / ZenKakuGothicNew-Medium.ttf / ZenKakuGothicNew-Bold.ttf
画面の文言に新しい漢字を足したら、もう一度実行してください。
（ゲームの漢字は AnimCJK の画データで描くので、フォントには入れなくてよい）
"""
import glob
import os
import subprocess
import sys

src = sys.argv[1]
chars = set()
for f in glob.glob('lib/**/*.dart', recursive=True):
    chars |= set(open(f, encoding='utf8').read())
chars |= {chr(c) for c in range(0x20, 0x7F)}       # ASCII
chars |= {chr(c) for c in range(0x3000, 0x3100)}   # 記号・ひらがな・カタカナ
chars |= {chr(c) for c in range(0xFF01, 0xFF5F)}   # 全角英数・記号
chars |= set('①②③④⑤⑥…・ー〜！？「」『』（）')
text = ''.join(sorted(c for c in chars if ord(c) >= 0x20))
fonts = {
    'ShipporiMinchoB1-ExtraBold.ttf': 'ShipporiMinchoB1-ExtraBold.ttf',
    'ZenKakuGothicNew-Medium.ttf': 'ZenKakuGothicNew-Medium.ttf',
    'ZenKakuGothicNew-Bold.ttf': 'ZenKakuGothicNew-Bold.ttf',
}
for name, out in fonts.items():
    subprocess.run([
        sys.executable, '-m', 'fontTools.subset', os.path.join(src, name),
        f'--text={text}', f'--output-file=assets/fonts/{out}',
        '--layout-features=*', '--no-hinting',
    ], check=True)
    print(out, os.path.getsize(f'assets/fonts/{out}'))
