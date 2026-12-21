/* =====================================================================
   🤖 위브 탭 — 첫 화면을 「큰 타일」로   (2026-12-21 신설, 부름 전용)

   위브 화면(weave_secretary)은 와파와 같은 내용을 씁니다. 길게 한 줄로
   늘어서 있어 어디가 어딘지 찾기 어려웠습니다. 여기서는 내용은 그대로
   두고, 첫 화면에 타일만 보여 주고, 누르면 그 부분만 보여 줍니다.
     #set 받는 방법 · #rule 사람별 규칙 · #tel 대신 걸기
     #app 앱 친구에게 · #log 기록 · #fee 요금 · 남은 시간
   ⚠ 와파 원본(wafa_secretary.html)과 생성기(gen_sec.py)는 건드리지 않습니다.
   ===================================================================== */
(function () {
  var EN = (window.AL && AL.lang === 'en');
  function T(k, e) { return EN ? e : k; }
  function E(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  var V = document.getElementById('view'); if (!V) return;
  var ws = document.querySelector('.ws');
  var hub = document.createElement('div'); hub.id = 'wvHub';
  var bar = document.createElement('div'); bar.id = 'wvBack'; bar.hidden = true;
  V.parentNode.insertBefore(hub, V); V.parentNode.insertBefore(bar, V);
  var unseen = 0;

  var css = document.createElement('style');
  css.textContent =
    '#wvHub{display:flex;flex-direction:column;gap:12px;margin-bottom:12px}' +
    '#wvHub .rc{display:flex;align-items:center;gap:12px;border:2.5px solid #f5a524;border-radius:18px;padding:16px;background:var(--raise,rgba(128,128,128,.06));cursor:pointer}' +
    '#wvHub .rc .tx{flex:1;min-width:0}#wvHub .rc b{display:block;font-size:18px}#wvHub .rc small{display:block;font-size:13.5px;opacity:.72;margin-top:3px;line-height:1.4}' +
    '#wvHub .sw2{width:58px;height:34px;border-radius:17px;background:rgba(128,128,128,.35);position:relative;flex:none;border:0;cursor:pointer}' +
    '#wvHub .sw2::after{content:"";position:absolute;left:4px;top:4px;width:26px;height:26px;border-radius:50%;background:#fff;transition:left .15s}' +
    '#wvHub .sw2.on{background:#22a55b}#wvHub .sw2.on::after{left:28px}' +
    '#wvHub .grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}' +
    '#wvHub .tl{border:1px solid var(--line,rgba(128,128,128,.25));border-radius:18px;padding:14px;background:var(--raise,rgba(128,128,128,.06));text-align:left;font:inherit;color:inherit;cursor:pointer;min-height:112px;display:flex;flex-direction:column;gap:4px}' +
    '#wvHub .tl i{font-style:normal;font-size:28px;line-height:1.1}#wvHub .tl b{font-size:16px}#wvHub .tl span{font-size:12.5px;opacity:.7;line-height:1.35}' +
    '#wvHub .nb{display:inline-block;background:#e53935;color:#fff;border-radius:10px;font-size:11.5px;padding:1px 7px;margin-left:6px;vertical-align:2px}' +
    '#wvBack{margin:0 0 10px}#wvBack button{background:none;border:0;color:var(--brand,#2f6fb0);font:inherit;font-weight:800;font-size:15px;padding:6px 0;cursor:pointer}';
  document.head.appendChild(css);

  var TILES = [
    ['tel',  '📤', T('대신 걸기', 'Call for me'),        T('용건을 적으면 위브가 전화해요', 'Weve calls with your message')],
    ['app',  '👥', T('부름 친구에게', 'To a Burum friend'), T('친구 폰이 진짜 전화처럼 울려요', 'Rings like a real call')],
    ['log',  '📝', T('받은 전화 기록', 'Call records'),   T('요약 · 대화 전체', 'Summary · full talk')],
    ['rule', '⭐', T('사람별 규칙', 'Per-person rules'),  T('누구에게 무엇을 전할지', 'What to tell whom')],
    ['set',  '⚙️', T('받는 방법', 'How Weve answers'),   T('목소리 · 인사말 · 내 이름', 'Voice · greeting · name')],
    ['fee',  '💰', T('요금 · 남은 시간', 'Fees · time left'), '']
  ];

  function view() {
    var h = (location.hash || '').replace('#', '');
    if (h === 'calls') h = 'log';
    return TILES.some(function (t) { return t[0] === h; }) ? h : 'hub';
  }
  function go(k) { if (k === 'hub') { history.pushState(null, '', location.pathname + location.search); apply(); } else location.hash = k; window.scrollTo(0, 0); }

  // 위브 화면이 그려질 때마다 각 카드에 이름표를 붙입니다.
  function tag() {
    var cards = Array.prototype.slice.call(V.children).filter(function (c) { return c.classList && c.classList.contains('card'); });
    cards.forEach(function (c) {
      if (c.dataset.sec) return;
      if (c.querySelector('#tg')) c.dataset.sec = 'set';
      else if (c.querySelector('#tgIn')) c.dataset.sec = 'set';
      else if (c.querySelector('#addR')) c.dataset.sec = 'rule';
      else if (c.querySelector('#telBox')) c.dataset.sec = 'tel';
      else if (c.querySelector('#pickGo')) c.dataset.sec = 'app';
      else if (c.querySelector('#calls')) c.dataset.sec = 'log';
      else c.dataset.sec = 'any';
    });
    // 요금 상자는 「받는 방법」 카드 안에 있어 따로 떼어 「요금」 카드로 옮깁니다.
    if (!V.querySelector('[data-sec="fee"]')) {
      var b = V.querySelector('.bill'), f = V.querySelector('details.fee'), left = V.querySelector('#left');
      if (b || f) {
        var c = document.createElement('div'); c.className = 'card'; c.dataset.sec = 'fee';
        c.innerHTML = '<h2>' + E(T('💰 요금 · 남은 시간', '💰 Fees · time left')) + '</h2>';
        if (left) { var p = document.createElement('p'); p.className = 'muted'; p.style.fontWeight = '700'; p.textContent = left.textContent; c.appendChild(p); }
        if (b) c.appendChild(b);
        if (f) { f.open = true; c.appendChild(f); }
        V.appendChild(c);
      }
    }
  }

  function paintHub() {
    var tg = document.getElementById('tg'), on = tg && tg.classList.contains('on');
    var left = document.getElementById('left'); var lt = left ? left.textContent.split(/[:：]\s*/).pop() : '';
    hub.innerHTML =
      '<div style="text-align:center"><img src="weve_badge_' + (EN ? 'en' : 'ko') + '.png" alt="" style="width:min(300px,78%);height:auto"></div>' +
      '<div class="rc" id="wvRc"><div class="tx"><b>📥 ' + E(T('대신 받기', 'Answer for me')) + '</b><small>' +
        E(on ? T('켜짐 · 걸려 오는 전화를 위브가 받아요', 'On · Weve answers your calls') : T('꺼짐 · 켜면 위브가 전화를 대신 받아요', 'Off · turn on to let Weve answer')) +
      '</small></div><button class="sw2' + (on ? ' on' : '') + '" id="wvSw" aria-label="' + E(T('대신 받기 켜기', 'Answer for me')) + '" aria-pressed="' + !!on + '"></button></div>' +
      '<div class="grid">' + TILES.map(function (t) {
        var sub = t[0] === 'fee' ? (lt ? T('남은 시간 ', 'Left: ') + lt : T('어떻게 차감되나요', 'How time is used')) : t[3];
        return '<button class="tl" data-go="' + t[0] + '"><i>' + t[1] + '</i><b>' + E(t[2]) + (t[0] === 'log' && unseen ? '<span class="nb">' + unseen + '</span>' : '') + '</b><span>' + E(sub) + '</span></button>';
      }).join('') + '</div>';
    hub.querySelector('#wvSw').onclick = function (e) { e.stopPropagation(); var r = document.getElementById('tg'); if (r) r.click(); };
    hub.querySelector('#wvRc').onclick = function () { go('set'); };
    hub.querySelectorAll('[data-go]').forEach(function (b) { b.onclick = function () { go(b.getAttribute('data-go')); }; });
  }

  function apply() {
    tag();
    var v = view();
    var detail = !!V.querySelector('#bk');          // 통화 한 건을 열어 본 화면
    var logo = V.querySelector('.wvlogo');
    if (logo) logo.hidden = true;   // 로고는 타일 위에 따로 보여 줍니다
    Array.prototype.forEach.call(V.children, function (c) {
      if (!c.dataset || !c.dataset.sec) return;
      c.hidden = !detail && (v === 'hub' ? c.dataset.sec !== 'any' : c.dataset.sec !== v && c.dataset.sec !== 'any');
    });
    hub.hidden = v !== 'hub' || detail;
    bar.hidden = v === 'hub' || detail;
    if (v !== 'hub') {
      var name = (TILES.filter(function (t) { return t[0] === v; })[0] || [])[2] || '';
      bar.innerHTML = '<button type="button">‹ ' + E(T('위브 처음 화면', 'Weve home')) + '</button> <b style="margin-left:6px">' + E(name) + '</b>';
      bar.querySelector('button').onclick = function () { go('hub'); };
    } else paintHub();
  }

  // 위 「‹」 는 이제 탭이므로 위브 첫 화면으로 돌아가게 합니다.
  var back = document.querySelector('.ws-top a');
  if (back) back.onclick = function () { if (view() !== 'hub') { go('hub'); return false; } back.style.visibility = 'hidden'; return false; };
  if (back && view() === 'hub') back.style.visibility = 'hidden';

  var busy = false;
  new MutationObserver(function () { if (busy) return; busy = true; requestAnimationFrame(function () { apply(); busy = false; if (back) back.style.visibility = view() === 'hub' && !V.querySelector('#bk') ? 'hidden' : ''; }); }).observe(V, { childList: true });
  window.addEventListener('hashchange', function () { apply(); if (back) back.style.visibility = view() === 'hub' ? 'hidden' : ''; });
  window.addEventListener('popstate', function () { apply(); });

  try {
    AL.sb.rpc('sec_unseen').then(function (r) { var d = r && r.data; unseen = (d && d.n) || 0; if (view() === 'hub') paintHub(); }, function () {});
  } catch (e) {}
})();
