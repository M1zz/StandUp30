#!/usr/bin/env python3
"""마케팅 스크린샷 목업 생성: HTML 생성 → 헤드리스 Chrome 렌더링.

슬라이드마다 layout 이 달라 배치가 다양함:
  hero-bleed  : 헤드라인 상단 중앙 + 정면 대형 폰, 하단 블리드
  left-text   : 좌측 정렬 텍스트 + 오른쪽으로 기운 폰
  text-bottom : 폰 상단 + 텍스트 하단
  flat-rotate : 평면 회전(-5°) 폰, 하단 블리드
  dark        : 다크 배경 반전 + 정면 폰
"""
import subprocess, sys, pathlib, tempfile

# 사용법: python3 scripts/make_marketing_screenshots.py [언어=ko] [파일 하나만]
# 원본은 한국어가 docs/screenshots/raw/, 다른 언어가 docs/screenshots/raw/<언어>/ (take_screenshots.sh 와 같다)
ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / "docs" / "screenshots" / "raw"
MARKETING = ROOT / "docs" / "screenshots" / "marketing"
WORK = pathlib.Path(tempfile.mkdtemp())
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1242, 2688

# ⚠️ 기계번역하지 않는다. 언어마다 따로 쓰고, 그 장의 화면에 실제로 보이는 것만 말한다.
SHOTS = {"ko": [
    ("01-home.png",    "hero-bleed",  "부모님 다리 힘,<br>한 달에 한 번 기록", "30초 의자 일어서기로 재요"),
    ("02-measure.png", "dark",        "화면을 안 봐도<br>소리로 세어 드려요", "일어설 때마다 하나, 둘, 셋"),
    ("03-result.png",  "flat-rotate", "30초면<br>측정이 끝나요", "끝나면 횟수를 말하고 저장해요"),
    ("04-history.png", "hero-bleed",  "달마다 달라진 걸<br>한눈에", "기록은 가족에게 글로 보낼 수 있어요"),
    ("05-guide.png",   "hero-bleed",  "처음이라도<br>그대로 따라 하면 돼요", "의자 놓기부터 안전 안내까지"),
], "en": [
    ("01-home.png",    "hero-bleed",  "Track your parents'<br>leg strength", "One 30-second chair stand test a month"),
    ("02-measure.png", "dark",        "No need to watch<br>the screen", "Every stand is counted out loud"),
    ("03-result.png",  "flat-rotate", "Done in<br>30 seconds", "Your result is saved for you"),
    ("04-history.png", "hero-bleed",  "See the change<br>month by month", "Share results with family as text"),
    ("05-guide.png",   "hero-bleed",  "First time?<br>Just follow along", "From placing the chair to staying safe"),
]}

BASE_CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
html,body {{ width:{W}px; height:{H}px; overflow:hidden; }}
body {{ background:#fff3ec; word-break:keep-all; font-family:-apple-system, "Apple SD Gothic Neo", sans-serif; position:relative; }}
.headline {{ font-size:100px; font-weight:800; color:#2a1712; letter-spacing:-2px; line-height:1.25; }}
.sub {{ font-size:52px; font-weight:500; color:#8a6a60; letter-spacing:-1px; }}
.phone {{ background:#17171a; border-radius:116px; border:3px solid #3a3a3e; padding:25px;
  box-shadow: 60px 90px 120px rgba(0,0,0,.28), 20px 30px 50px rgba(0,0,0,.18); }}
.phone img {{ width:100%; display:block; border-radius:92px; }}
"""

LAYOUTS = {
    # 1) 정면 대형, 하단 블리드
    "hero-bleed": """
.headline { text-align:center; margin-top:200px; padding:0 60px; }
.sub { text-align:center; margin-top:52px; }
.wrap { display:flex; justify-content:center; margin-top:110px; }
.phone { width:1000px; }
""",
    # 2) 좌측 정렬 텍스트 + 오른쪽 기울기, 오른쪽 블리드
    "left-text": """
.headline { text-align:left; margin:300px 0 0 110px; }
.sub { text-align:left; margin:48px 0 0 114px; }
.wrap { perspective:2600px; perspective-origin:30% 30%; position:absolute; left:300px; top:990px; }
.phone { width:840px; transform:rotateY(16deg) rotateX(2deg); }
""",
    # 3) 폰 상단, 텍스트 하단
    "text-bottom": """
.wrap { perspective:2800px; perspective-origin:50% 40%; display:flex; justify-content:center; margin-top:170px; }
.phone { width:880px; transform:rotateY(-10deg) rotateX(2deg); }
.headline { text-align:center; margin-top:120px; padding:0 70px; }
.sub { text-align:center; margin-top:48px; }
""",
    # 4) 평면 회전, 좌측 치우침 + 하단 블리드
    "flat-rotate": """
.headline { text-align:center; margin-top:200px; padding:0 60px; }
.sub { text-align:center; margin-top:52px; }
.wrap { position:absolute; left:120px; top:850px; }
.phone { width:1010px; transform:rotate(-6deg); }
""",
    # 5) 다크 배경 반전 + 정면
    "dark": """
body { background:#1d1210; }
.headline { color:#f5f5f7; text-align:center; margin-top:200px; padding:0 60px; }
.sub { color:#c9a79c; text-align:center; margin-top:52px; }
.wrap { display:flex; justify-content:center; margin-top:110px; }
.phone { width:930px; border-color:#48484e;
  box-shadow: 0 0 160px rgba(230,100,70,.30), 40px 70px 110px rgba(0,0,0,.55); }
""",
}

# text-bottom 은 폰이 먼저 오는 DOM 순서
BODY_TEXT_FIRST = '<div class="headline">{headline}</div><div class="sub">{sub}</div><div class="wrap"><div class="phone"><img src="{img}"></div></div>'
BODY_PHONE_FIRST = '<div class="wrap"><div class="phone"><img src="{img}"></div></div><div class="headline">{headline}</div><div class="sub">{sub}</div>'

HTML = """<!doctype html><html><head><meta charset="utf-8"><style>
{base}{layout}
</style></head><body>{body}</body></html>"""

def main(lang="ko", only=None):
    SRC = RAW if lang == "ko" else RAW / lang
    OUT = MARKETING / lang
    OUT.mkdir(parents=True, exist_ok=True)
    for fname, layout, headline, sub in SHOTS[lang]:
        if only and fname != only:
            continue
        body_tpl = BODY_PHONE_FIRST if layout == "text-bottom" else BODY_TEXT_FIRST
        body = body_tpl.format(headline=headline, sub=sub, img=(SRC / fname).as_uri())
        html_path = WORK / (fname.replace(".png", ".html"))
        html_path.write_text(HTML.format(base=BASE_CSS, layout=LAYOUTS[layout], body=body), encoding="utf-8")
        out_png = OUT / fname
        subprocess.run([CHROME, "--headless=new", f"--screenshot={out_png}",
                        f"--window-size={W},{H}", "--force-device-scale-factor=1",
                        "--hide-scrollbars", "--disable-gpu", html_path.as_uri()],
                       check=True, capture_output=True)
        print(f"rendered {out_png}")

if __name__ == "__main__":
    args = sys.argv[1:]
    lang = args.pop(0) if args and args[0] in SHOTS else "ko"
    main(lang, args[0] if args else None)
