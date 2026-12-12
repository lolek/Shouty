#!/usr/bin/env python3
"""Builds the help.lolek.cz pages (home + LolCaps) from the Mbox landing's design system.

Output: home.html, lolcaps.html — each a self-contained Custom HTML block.
Media URLs are filled from media.json ({"icon": url, "whistle-on": url, ...}) when present.
"""
import json
from pathlib import Path

D = Path(__file__).parent
head = (D / "base_head.html").read_text()
css = (D / "base.css").read_text()
reveal = (D / "reveal.js").read_text()
media = json.loads((D / "media.json").read_text()) if (D / "media.json").exists() else {}

MBOX_IMG = "https://help.lolek.cz/wp-content/uploads/2026/12/mbox-front.jpg"
ICON = media.get("icon", "https://raw.githubusercontent.com/lolek/LolCaps/main/Resources/AppIcon.png")
SHOUTY_DL = "https://github.com/lolek/LolCaps/releases/latest/download/LolCaps.zip"
SHOUTY_GH = "https://github.com/lolek/LolCaps"
MBOX_DL = "https://github.com/lolek/digidesign-mbox-driver/releases/download/v1.0.0/MboxDriver-1.0.0.pkg"
MBOX_GH = "https://github.com/lolek/digidesign-mbox-driver"

PACKS = [("whistle", "Slide Whistle", "fiiiuup! / fiuuuu…", "default"),
         ("horn", "Air Horn &amp; Sad Trombone", "BWAP-BWAAAP! / wah-wah-waaah", ""),
         ("arcade", "Arcade Power-Up", "8-bit power-up / power-down", ""),
         ("boing", "Boing &amp; Bloop", "cartoon spring / water drop", "")]


def snd(name):
    return media.get(name, f"https://raw.githubusercontent.com/lolek/LolCaps/main/Resources/Sounds/{name}.wav")


EXTRA_CSS = """
/* --- shared additions for the multi-project site --- */
.mbx .brand small{font-family:"JetBrains Mono";font-weight:400;letter-spacing:.04em;color:var(--muted);font-size:12px;margin-left:6px}
.mbx.green{--amber:#3fdc72}
.mbx.green .hero:before{background:radial-gradient(circle,rgba(63,220,114,.14),transparent 62%)}
.mbx.green .btn.primary{color:#04210f;box-shadow:0 10px 30px -10px rgba(63,220,114,.55)}
.mbx.green .btn.primary:hover{box-shadow:0 16px 40px -12px rgba(63,220,114,.7)}
.mbx.green .final{background:radial-gradient(ellipse at top,rgba(63,220,114,.16),transparent 60%),var(--panel)}
.mbx.green .node.hl{border-color:rgba(63,220,114,.5)}
/* home: project tiles */
.mbx .tiles{display:grid;grid-template-columns:1fr 1fr;gap:22px}
.mbx .tile{position:relative;display:flex;flex-direction:column;background:var(--panel);border:1px solid var(--line);border-radius:24px;padding:34px;text-decoration:none;overflow:hidden;transition:border-color .3s,transform .3s}
.mbx .tile:hover{transform:translateY(-6px)}
.mbx .tile.amber:hover{border-color:rgba(255,178,62,.55)}
.mbx .tile.green:hover{border-color:rgba(63,220,114,.55)}
.mbx .tile:before{content:"";position:absolute;inset:auto -30% -55% auto;width:420px;height:420px;border-radius:50%;pointer-events:none;opacity:.9}
.mbx .tile.amber:before{background:radial-gradient(circle,rgba(255,178,62,.14),transparent 65%)}
.mbx .tile.green:before{background:radial-gradient(circle,rgba(63,220,114,.14),transparent 65%)}
.mbx .tile .art{height:190px;display:flex;align-items:center;margin-bottom:26px}
.mbx .tile .art img{height:100%;width:auto;border-radius:18px;object-fit:cover}
.mbx .tile .art img.photo{width:150px;object-position:50% 14%;border:1px solid var(--line)}
.mbx .tile .kind{font-family:"JetBrains Mono";font-size:12px;letter-spacing:.1em;text-transform:uppercase;color:var(--muted)}
.mbx .tile h3{font-size:clamp(30px,3.4vw,42px);margin:10px 0 12px}
.mbx .tile p{color:var(--muted);margin:0 0 26px;font-size:16.5px}
.mbx .tile .more{margin-top:auto;font-family:"Space Grotesk";font-weight:600;display:inline-flex;gap:8px;align-items:center}
.mbx .tile.amber .more{color:#ffb23e}.mbx .tile.green .more{color:#3fdc72}
.mbx .tile .more span{transition:transform .25s}.mbx .tile:hover .more span{transform:translateX(5px)}
.mbx .chips{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 24px}
.mbx .chips span{font-family:"JetBrains Mono";font-size:12px;color:var(--silver);border:1px solid var(--line);border-radius:999px;padding:4px 10px;background:#0f1114}
.mbx .about{display:grid;grid-template-columns:1fr 1fr 1fr;gap:16px}
/* shouty: menu bar demo */
.mbx .menubar{width:100%;max-width:470px;border-radius:18px;overflow:hidden;border:1px solid var(--line);background:linear-gradient(180deg,#1e2a3a,#0f1520);box-shadow:0 40px 80px -30px rgba(0,0,0,.8)}
.mbx .menubar .bar{height:34px;display:flex;align-items:center;justify-content:flex-end;gap:16px;padding:0 14px;background:rgba(255,255,255,.08);backdrop-filter:blur(10px);font-family:-apple-system,system-ui,sans-serif;font-size:13px;color:#e9ebee}
.mbx .menubar .bar .dim{opacity:.75}
.mbx .capsicon{width:26px;height:20px;border-radius:5px;display:grid;place-items:center;transition:background .18s,transform .18s}
.mbx .capsicon svg{width:15px;height:15px;fill:none;stroke:#e9ebee;stroke-width:1.7;stroke-linejoin:round}
.mbx .capsicon.on{background:#34c759;transform:scale(1.08)}
.mbx .capsicon.on svg{stroke:#fff;stroke-width:2}
.mbx .menubar .desk{height:260px;display:grid;place-items:center;text-align:center;padding:24px;position:relative}
.mbx .menubar .desk img{display:block;width:96px!important;height:96px;aspect-ratio:auto!important;border-radius:0!important;margin:0 auto 14px;filter:drop-shadow(0 12px 24px rgba(0,0,0,.5))}
.mbx .menubar .desk .say{font-family:"Space Grotesk";font-size:22px;font-weight:600}
.mbx .menubar .desk .sub{color:var(--muted);font-size:14px;margin-top:6px}
.mbx .menubar .desk kbd{font-family:"JetBrains Mono";font-size:12px;border:1px solid #3a404a;border-bottom-width:3px;border-radius:6px;padding:2px 7px;background:#151a22;color:var(--silver)}
.mbx .menubar.on{border-color:rgba(63,220,114,.6);box-shadow:0 0 0 4px rgba(63,220,114,.25),0 40px 80px -30px rgba(0,0,0,.8)}
.mbx .demo-btn{margin-top:14px;font:inherit;font-size:13px;background:none;border:1px dashed var(--line);color:var(--muted);border-radius:8px;padding:6px 12px;cursor:pointer}
.mbx .demo-btn:hover{color:var(--text);border-color:#454b55}
/* shouty: sound packs */
.mbx .packs{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}
.mbx .pack{background:var(--panel);border:1px solid var(--line);border-radius:18px;padding:22px}
.mbx .pack h3{font-size:19px;margin:0 0 6px}
.mbx .pack .what{color:var(--muted);font-size:14.5px;margin:0 0 16px;min-height:44px}
.mbx .pack .def{font-family:"JetBrains Mono";font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:var(--amber);margin-bottom:8px;min-height:14px}
.mbx .play{display:flex;gap:8px}
.mbx .play button{flex:1;font-family:"Space Grotesk";font-weight:600;font-size:14px;border-radius:10px;padding:9px 0;cursor:pointer;border:1px solid var(--line);background:#0f1114;color:var(--text);transition:border-color .2s,background .2s}
.mbx .play button:hover{border-color:var(--amber)}
.mbx .play button.playing{background:var(--amber);color:#04210f;border-color:var(--amber)}
@media (max-width:960px){.mbx .tiles,.mbx .about{grid-template-columns:1fr}.mbx .packs{grid-template-columns:1fr 1fr}}
@media (max-width:560px){.mbx .packs{grid-template-columns:1fr}.mbx .tile{padding:26px}}
"""

CAPS_SVG = '<svg viewBox="0 0 16 16"><path d="M8 1.8 2.2 8h3.2v3.2h5.2V8h3.2Z"/><rect x="5.4" y="12.6" width="5.2" height="1.8" rx=".4"/></svg>'


def page(body, extra_class=""):
    return (head + "<style>" + css + EXTRA_CSS + "</style>\n"
            + f'<div class="mbx {extra_class}">\n' + body + "\n</div>\n<script>" + reveal + "</script>\n")


def topbar(brand_href, brand, nav):
    links = "".join(f'<a href="{h}">{t}</a>' for t, h in nav)
    return (f'<header class="top"><div class="wrap">\n  <a class="brand" href="{brand_href}"><i></i>{brand}</a>\n'
            f'  <nav>{links}</nav>\n</div></header>\n')


FOOTER = ('<footer><div class="wrap">\n  <span>© 2026 Lolek · Free &amp; open source (MIT) · '
          '<a href="https://github.com/lolek">github.com/lolek</a></span>\n  <span>{extra}</span>\n</div></footer>')

# ---------------------------------------------------------------- HOME
home_body = topbar("/", "LOLEK'S MAC TOOLS", [("Mbox Driver", "/mbox-driver/"), ("LolCaps", "/lolcaps/"), ("GitHub", "https://github.com/lolek")]) + f"""
<section class="hero" id="top" style="padding-bottom:40px"><div class="wrap" style="grid-template-columns:1fr">
  <div>
    <span class="eyebrow rv">Free <b>·</b> Open source <b>·</b> Native</span>
    <h1 class="rv d1">Small Mac tools that fix <em>one annoying thing.</em></h1>
    <p class="lead rv d2" style="max-width:680px">Each tool does one job, does it well, and costs nothing.</p>
  </div>
</div></section>

<section class="s" style="padding-top:20px"><div class="wrap">
  <div class="tiles">
    <a class="tile amber rv" href="/mbox-driver/">
      <div class="art"><img class="photo" src="{MBOX_IMG}" alt="Digidesign Mbox" width="900" height="1600"></div>
      <div class="kind">Audio driver · macOS 12+</div>
      <h3>Mbox Driver</h3>
      <p>Brings the original 2002 Digidesign Mbox back to life on Apple Silicon and current macOS. Works in Logic, Ableton, GarageBand and every Core Audio app.</p>
      <div class="chips"><span>2 in / 2 out</span><span>24-bit · 48 kHz</span><span>No kernel extensions</span></div>
      <span class="more">Explore Mbox Driver <span>→</span></span>
    </a>
    <a class="tile green rv d1" href="/lolcaps/">
      <div class="art"><img src="{ICON}" alt="LolCaps icon" width="190" height="190"></div>
      <div class="kind">Menu bar app · macOS 13+</div>
      <h3>LolCaps</h3>
      <p>A can't-miss Caps Lock indicator for the menu bar — with silly sounds. Stop glancing down at the keyboard LED. STOP SHOUTING BY ACCIDENT.</p>
      <div class="chips"><span>Green ⇪ badge</span><span>Sound packs</span><span>Auto-updates</span></div>
      <span class="more">Explore LolCaps <span>→</span></span>
    </a>
  </div>
</div></section>

<section class="s" style="padding-top:10px"><div class="wrap">
  <div class="about">
    <div class="card rv"><div class="i">01</div><h3>Free, for real</h3><p>No accounts, no subscriptions, no tracking inside the apps. MIT-licensed source on GitHub.</p></div>
    <div class="card rv d1"><div class="i">02</div><h3>Native &amp; tiny</h3><p>Plain Swift and C, universal binaries for Apple Silicon and Intel. Nothing runs that doesn't have to.</p></div>
    <div class="card rv d2"><div class="i">03</div><h3>Found a bug?</h3><p>Open an issue on the project's GitHub page — every report gets read.</p></div>
  </div>
</div></section>
""" + FOOTER.format(extra="Not affiliated with Apple or Avid. All trademarks belong to their owners.")

# ---------------------------------------------------------------- SHOUTY
pack_cards = "".join(f"""
    <div class="pack rv{' d1' if i % 4 == 1 else ' d2' if i % 4 == 2 else ' d3' if i % 4 == 3 else ''}">
      <div class="def">{'Default' if d else ''}</div>
      <h3>{t}</h3>
      <p class="what">{w}</p>
      <div class="play"><button data-src="{snd(k + '-on')}">▶ On</button><button data-src="{snd(k + '-off')}">▶ Off</button></div>
    </div>""" for i, (k, t, w, d) in enumerate(PACKS))

shouty_body = topbar("/", "LOLCAPS <small>by Lolek's Mac Tools</small>", [("Try it", "#top"), ("Sounds", "#sounds"), ("Install", "#install"), ("FAQ", "#faq"), ("All tools", "/"), ("GitHub", SHOUTY_GH)]) + f"""
<section class="hero" id="top"><div class="wrap">
  <div>
    <span class="eyebrow rv">Caps Lock indicator <b>·</b> macOS menu bar</span>
    <h1 class="rv d1">STOP<br><em>SHOUTING.</em></h1>
    <p class="lead rv d2">LolCaps puts a big green ⇪ badge in your menu bar the moment Caps Lock turns on — and plays a silly sound so you notice even when you're not looking. No more glancing down at a tiny keyboard LED.</p>
    <div class="cta rv d3">
      <a class="btn primary" href="{SHOUTY_DL}">Download for macOS</a>
      <a class="btn ghost" href="{SHOUTY_GH}">View on GitHub</a>
    </div>
    <div class="fine rv d3"><span>macOS 13 or later</span><span>Apple Silicon &amp; Intel</span><span>No permissions needed</span></div>
  </div>
  <div class="device rv d2">
    <div class="menubar" id="shdemo">
      <div class="bar"><span class="dim">Wi-Fi</span><span class="dim">100%</span><span class="capsicon" id="shicon">{CAPS_SVG}</span><span>Mon 9:41</span></div>
      <div class="desk">
        <div>
          <img src="{ICON}" alt="LolCaps icon" width="96" height="96">
          <div class="say" id="shsay">Press <kbd>⇪ caps lock</kbd></div>
          <div class="sub" id="shsub">Try it right here — this page reacts like LolCaps does.</div>
          <button class="demo-btn" id="shtoggle" type="button">No keyboard? Tap to toggle</button>
        </div>
      </div>
    </div>
  </div>
</div></section>

<div class="strip"><div class="wrap">
  <div class="spec"><div class="k">Indicator</div><div class="v">Green ⇪ badge</div></div>
  <div class="spec"><div class="k">Sound packs</div><div class="v">4 + classic</div></div>
  <div class="spec"><div class="k">Permissions</div><div class="v">None</div></div>
  <div class="spec"><div class="k">Updates</div><div class="v">Automatic</div></div>
</div></div>

<section class="s" id="sounds"><div class="wrap">
  <div class="sh rv"><div><div class="n">01 / SOUNDS</div><h2>Pick your noise.</h2></div><p>Every sound is synthesized from scratch for LolCaps — original and free. Switch packs (or turn sound off) from the menu.</p></div>
  <div class="packs">{pack_cards}
  </div>
</div></section>

<section class="s" id="install" style="padding-top:20px"><div class="wrap">
  <div class="sh rv"><div><div class="n">02 / INSTALL</div><h2>Three steps.</h2></div><p>One-time setup. After that LolCaps keeps itself up to date.</p></div>
  <div class="steps" style="grid-template-columns:repeat(3,1fr)">
    <div class="card rv"><div class="i">01</div><h3>Download</h3><p>Get <code>LolCaps.zip</code> from the latest release and unzip it.</p></div>
    <div class="card rv d1"><div class="i">02</div><h3>Move &amp; open</h3><p>Drag <b>LolCaps.app</b> to Applications. The first time, right-click it and choose <b>Open</b> — LolCaps isn't notarized by Apple.</p></div>
    <div class="card rv d2"><div class="i">03</div><h3>Make it yours</h3><p>Click the ⇪ icon in the menu bar: pick a sound pack, turn on <b>Launch at Login</b>, optionally add a green screen border.</p></div>
  </div>
</div></section>

<section class="s" id="faq" style="padding-top:20px"><div class="wrap">
  <div class="sh rv"><div><div class="n">03 / FAQ</div><h2>Questions.</h2></div></div>
  <div class="faq">
    <details class="rv"><summary>Why does LolCaps need no permissions?</summary><p>It reads the Caps Lock state the same way the keyboard LED does. It never sees what you type, so macOS doesn't need to ask for Accessibility or Input Monitoring access.</p></details>
    <details class="rv"><summary>Can I turn the sounds off?</summary><p>Yes. Menu bar icon › <b>Sound</b> › <b>Off</b>. You can also choose the quiet <b>Classic</b> pack with the system's Tink and Pop.</p></details>
    <details class="rv"><summary>How do updates work?</summary><p>LolCaps checks GitHub Releases at launch and every six hours. When there's a new version it asks first, then downloads, verifies and relaunches itself. You can switch automatic checks off in the menu.</p></details>
    <details class="rv"><summary>macOS says it can't check the app for malicious software.</summary><p>That's because LolCaps isn't notarized by Apple. Right-click the app › <b>Open</b> › <b>Open</b>, once. The full source code is on GitHub if you'd like to check it — or build it yourself with <code>build.command</code>.</p></details>
    <details class="rv"><summary>Wasn't this called Shouty?</summary><p>Yes — LolCaps was called Shouty up to version 1.5.2. If you have Shouty, just choose <b>Check for Updates…</b> in its menu: it updates to LolCaps and keeps your settings. The app in Applications keeps its old file name, Shouty.app.</p></details>
    <details class="rv"><summary>How do I uninstall it?</summary><p>Quit LolCaps from its menu and move <b>LolCaps.app</b> to the Trash.</p></details>
  </div>
</div></section>

<div class="final rv">
  <h2>Never SHOUT by accident again.</h2>
  <p>Free, tiny, open source. Takes ten seconds to install.</p>
  <div class="cta">
    <a class="btn primary" href="{SHOUTY_DL}">Download LolCaps</a>
    <a class="btn ghost" href="{SHOUTY_GH}/issues">Report a problem</a>
  </div>
</div>
""" + FOOTER.format(extra='<a href="/">← All tools</a> · Not affiliated with Apple.') + f"""
<script>
(function(){{
  var demo=document.getElementById('shdemo'),icon=document.getElementById('shicon'),say=document.getElementById('shsay'),sub=document.getElementById('shsub');
  var on=false,audio={{on:new Audio({json.dumps(snd('whistle-on'))}),off:new Audio({json.dumps(snd('whistle-off'))})}};
  function set(v,sound){{
    if(v===on)return; on=v;
    demo.classList.toggle('on',on); icon.classList.toggle('on',on);
    say.innerHTML=on?'CAPS LOCK IS ON':'Press <kbd>⇪ caps lock</kbd>';
    sub.textContent=on?'See the green badge up there? That\\'s LolCaps.':'Try it right here — this page reacts like LolCaps does.';
    if(sound){{var a=on?audio.on:audio.off;try{{a.currentTime=0;a.play();}}catch(e){{}}}}
  }}
  function sync(e){{if(e&&e.getModifierState)set(e.getModifierState('CapsLock'),true);}}
  document.addEventListener('keydown',sync);document.addEventListener('keyup',sync);
  document.getElementById('shtoggle').addEventListener('click',function(){{set(!on,true);}});
  var current=null;
  document.querySelectorAll('.mbx .play button').forEach(function(b){{
    var a=new Audio(b.getAttribute('data-src'));
    a.addEventListener('ended',function(){{b.classList.remove('playing');}});
    b.addEventListener('click',function(){{
      if(current&&current!==a){{current.pause();}}
      document.querySelectorAll('.mbx .play button.playing').forEach(function(x){{x.classList.remove('playing');}});
      a.currentTime=0;a.play();current=a;b.classList.add('playing');
    }});
  }});
}})();
</script>"""

(D / "home.html").write_text(page(home_body))
(D / "lolcaps.html").write_text(page(shouty_body, "green"))
print("ok", len((D / "home.html").read_text()), len((D / "lolcaps.html").read_text()))
