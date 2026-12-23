/* =====================================================================
   👤 「나」 화면 — 한 줄 메뉴로   (2026-12-21 신설)

   전에는 별칭 · 언어 · 모양(색 20가지) · 데이터 · 알림 · 이용권 · 계정이
   한 화면에 길게 펼쳐져 폰으로 열다섯 화면쯤 내려가야 했습니다.
   이제 첫 화면은 메뉴 목록만 보이고, 누르면 그 내용만 보입니다.
   ⚠ 내용(HTML · 스크립트)은 그대로 두고 자리만 묶습니다. id 도 그대로입니다.
   ⚠ 사업자 정보(footer)는 법에 따라 첫 화면에 늘 보이게 둡니다.
   ===================================================================== */
(function () {
  var EN = (window.AL && AL.lang === 'en');
  function T(k, e) { return EN ? e : k; }
  function E(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  var W = document.querySelector('.wrap'); if (!W) return;

  // 위브는 아래 탭에 있으므로 여기 카드는 뺍니다.
  var wv = document.getElementById('weveEntry'); if (wv) wv.remove();

  // .sect 이름표 → 묶음
  var MAP = { meAliases: 'alias', aliasNew: 'alias', lgTitle: 'lang', thTitle: 'look', dtTitle: 'data', dtSave: 'data',
              prefTitle: 'alert', plTitle: 'plan', sgTitle: 'plan', prSect: 'more', acSect: 'more', adTitle: 'admin', meAccount: 'account' };
  var KEEP = { faceBg: 1, faceBox: 1, facePick: 1, err: 1, ok: 1 };   // 겹쳐 뜨는 창 · 알림글은 제자리에
  var box = {}, order = [];
  function grp(k) { if (!box[k]) { var d = document.createElement('div'); d.className = 'mm-g'; d.dataset.g = k; d.hidden = true; box[k] = d; order.push(k); } return box[k]; }

  var kids = Array.prototype.slice.call(W.children), cur = null, anchor = null;
  kids.forEach(function (el) {
    if (el.tagName === 'SCRIPT' || el.tagName === 'FOOTER' || KEEP[el.id]) return;
    if (el.classList.contains('tophead') || el.id === 'nureumEntry' || el.id === 'firstGuide') return;
    var key = el.classList.contains('sect') ? (el.getAttribute('data-t') || el.id) : null;
    if (el.id === 'adminBox') key = 'adTitle';
    if (el.classList.contains('signout-zone')) key = 'meAccount';
    if (key && MAP[key]) cur = MAP[key];
    if (el.querySelector && el.querySelector('a[href="alias_keep.html"]') && !key) { el.remove(); return; }   // 보관함은 메뉴에서 바로 갑니다
    if (!cur) return;
    if (!anchor) anchor = el;
    grp(cur).appendChild(el);
  });
  // 계정 삭제 링크(맨 아래 가운데) — 계정 묶음 끝에 붙어 있도록
  Array.prototype.slice.call(W.children).forEach(function (el) { if (el.querySelector && el.querySelector('a[href="alias_delete.html"]') && el.parentNode === W) grp('account').appendChild(el); });

  var menu = document.createElement('div'); menu.id = 'mmList';
  var bar = document.createElement('div'); bar.id = 'mmBack'; bar.hidden = true;
  var foot = W.querySelector('footer');
  var at = foot || null;
  W.insertBefore(menu, at); W.insertBefore(bar, at);
  order.forEach(function (k) { W.insertBefore(box[k], at); });

  var css = document.createElement('style');
  css.textContent =
    '#mmList{display:flex;flex-direction:column;border-radius:18px;overflow:hidden;border:1px solid var(--line,rgba(128,128,128,.25));background:var(--raise,rgba(128,128,128,.05));margin:6px 0 8px}' +
    '#mmList a,#mmList button{display:flex;align-items:center;gap:12px;padding:15px 14px;border:0;border-bottom:1px solid var(--line,rgba(128,128,128,.2));background:none;color:inherit;font:inherit;text-align:left;text-decoration:none;cursor:pointer;width:100%}' +
    '#mmList > :last-child{border-bottom:0}' +
    '#mmList i{font-style:normal;font-size:21px;width:28px;text-align:center;flex:none}' +
    '#mmList .t{flex:1;min-width:0}#mmList b{display:block;font-size:16px}#mmList small{display:block;font-size:12.5px;opacity:.68;margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}' +
    '#mmList .ar{opacity:.45;font-size:20px}' +
    '#mmBack{display:flex;align-items:center;gap:8px;margin:0 0 6px}#mmBack button{background:none;border:0;color:var(--steel,#5b8def);font:inherit;font-weight:800;font-size:15px;padding:6px 0;cursor:pointer}#mmBack b{font-size:18px}' +
    '.mm-g > .sect:first-child{margin-top:4px}#nureumEntry{display:none!important}' +
    '#firstGuide[hidden],#mmList[hidden],#mmBack[hidden]{display:none!important}';   /* 🔴 2026-12-23 메뉴 목록에 display:flex 를 줘서 hidden 이 안 먹었습니다 → 항목을 눌러도 목록이 그대로 남고 내용은 맨 아래에 붙었습니다 */   /* 🔴 2026-12-23 처음 안내는 늦게 그려지며 display 를 직접 켜서 hidden 이 안 먹었습니다 → 메뉴를 열면 늘 위에 떴습니다 */   /* 누름은 메뉴 안에 있습니다 */
  document.head.appendChild(css);

  function txt(id) { var e = document.getElementById(id); return e ? (e.textContent || '').trim() : ''; }
  function shown(id) { var e = document.getElementById(id); return !!e && e.style.display !== 'none'; }
  var ITEMS = [
    ['alias',   '🪪', T('내 별칭', 'My aliases'),              function () { return T('상대에게 보일 이름 · 만들기', 'Names others see · create'); }],
    ['plan',    '🎫', T('이용권 · 저장 공간', 'Plan · storage'), function () { return txt('planNow'); }],
    ['alert',   '🔔', T('알림 · 첫 화면', 'Alerts · first screen'), function () { return T('소리 · 진동 · 앱을 열면 처음 보일 화면', 'Sound · vibration · start screen'); }],
    ['look',    '🎨', T('화면 꾸미기', 'Look'),                 function () { return T('밝기 · 색 · 말풍선 · 글씨 크기', 'Brightness · colors · bubbles · text size'); }],
    ['data',    '📶', T('데이터 아끼기', 'Data saver'),          function () { return T('쓴 양 보기 · 와이파이에서만', 'Usage · Wi-Fi only'); }],
    ['lang',    '🌐', T('언어', 'Language'),                    function () { return EN ? 'English · 한국어' : '한국어 · English'; }],
    ['@keep',   '🗂', T('보관함', 'Saved files'),               function () { return T('저장해 둔 사진 · 파일', 'Photos and files you kept'); }, 'alias_keep.html'],
    ['@nureum', '🔴', T('누름 · 한 사람과 바로', 'Nureum · one person, one tap'), function () { return T('바탕화면 아이콘을 누르면 바로 전화', 'Home-screen icon calls right away'); }, 'nureum.html', function () { return shown('nureumEntry'); }],
    ['@help',   '❓', T('사용법 · 고객센터', 'Help · support'), function () { return T('자주 묻는 질문 · 1:1 문의', 'FAQ · ask us'); }, 'support.html'],
    ['more',    '🤝', T('추천 · 함께 쓰면 좋은 앱', 'Referral · related apps'), function () { return ''; }],
    ['admin',   '🛠', T('관리자', 'Admin'),                     function () { return ''; }, null, function () { return shown('adminBox'); }],
    ['account', '⚙️', T('계정', 'Account'),                    function () { return T('계정 번호 · 로그아웃 · 계정 삭제', 'Account ID · sign out · delete'); }]
  ];

  function paint() {
    menu.innerHTML = ITEMS.filter(function (it) { return (!it[5] || it[5]()) && (it[0].charAt(0) === '@' || box[it[0]]); }).map(function (it) {
      var sub = it[3]() || '';
      var inner = '<i aria-hidden="true">' + it[1] + '</i><span class="t"><b>' + E(it[2]) + '</b>' + (sub ? '<small>' + E(sub) + '</small>' : '') + '</span><span class="ar">›</span>';
      return it[4] ? '<a href="' + it[4] + '">' + inner + '</a>' : '<button type="button" data-g="' + it[0] + '">' + inner + '</button>';
    }).join('');
    menu.querySelectorAll('[data-g]').forEach(function (b) { b.onclick = function () { open(b.getAttribute('data-g')); }; });
  }

  function view() { var h = (location.hash || '').replace('#', ''); return box[h] ? h : ''; }
  function apply() {
    var v = view();
    order.forEach(function (k) { box[k].hidden = k !== v; });
    menu.hidden = !!v; bar.hidden = !v;
    var top = ['nureumEntry', 'firstGuide'].map(function (i) { return document.getElementById(i); });
    if (top[1]) top[1].hidden = !!v;
    if (foot) foot.hidden = !!v;
    var head = W.querySelector('.tophead'); if (head) head.style.display = v ? 'none' : '';
    if (v) {
      var it = ITEMS.filter(function (x) { return x[0] === v; })[0];
      bar.innerHTML = '<button type="button">‹ ' + E(T('나', 'Me')) + '</button><b>' + E(it ? it[2] : '') + '</b>';
      bar.querySelector('button').onclick = function () { close(); };
    } else paint();
  }
  function open(k) { if (box[k]) { location.hash = k; window.scrollTo(0, 0); } }
  function close() { history.pushState(null, '', location.pathname + location.search); apply(); window.scrollTo(0, 0); }
  window.addEventListener('hashchange', apply);
  window.addEventListener('popstate', apply);
  window.MeMenu = { open: open };
  apply();
  setTimeout(function () { if (!view()) paint(); }, 1500);   // 이용권 · 관리자 · 누름 표시가 늦게 채워지면 다시
  setTimeout(function () { if (!view()) paint(); }, 4000);
})();
