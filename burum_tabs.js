/* =====================================================================
   부름 아래 탭 4개 — 💬 대화 · 📞 전화 · 🤖 위브 · 👤 나   (2026-12-21 신설)

   대표님 말씀: "부름은 정말 단순하고 이해하기 쉽게."
   전에는 연락처 · 통화기록 · 나 3개였고, 위브(전화비서)는 「나」 화면
   안쪽 카드에 숨어 있었습니다. 이제 위브가 탭 하나입니다.

   쓰는 법:  <nav class="tabbar" data-on="talk|call|weve|me"></nav>
             <script src="burum_tabs.js"></script>
   숫자 띄우기: BTabs.badge('talk', 3)
   ===================================================================== */
(function () {
  var EN = (window.AL && AL.lang === 'en');
  var TABS = [
    ['talk', 'alias_contacts.html',  '💬', '대화', 'Chats'],
    ['call', 'alias_calls.html',     '📞', '전화', 'Calls'],
    ['weve', 'weave_secretary.html', '🤖', '위브', 'Weve'],
    ['me',   'alias_me.html',        '👤', '나',   'Me']
  ];
  var css = document.createElement('style');
  css.textContent =
    '.tabbar.bt{padding:6px 0 calc(8px + env(safe-area-inset-bottom))}' +
    '.tabbar.bt a{display:flex;flex-direction:column;align-items:center;gap:2px;padding:6px 2px 4px;font-size:12.5px;font-weight:700;position:relative}' +
    '.tabbar.bt a i{font-style:normal;font-size:23px;line-height:1.1;filter:grayscale(1);opacity:.55}' +
    '.tabbar.bt a.on i{filter:none;opacity:1}' +
    '.tabbar.bt a.on{color:var(--steel)}' +
    '.tabbar.bt .tb-badge{position:absolute;top:0;left:calc(50% + 6px);margin:0}' +
    'body.tabbed{padding-bottom:calc(84px + env(safe-area-inset-bottom))}';
  document.head.appendChild(css);

  function E(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  var navs = [];
  function paint(nav) {
    var on = nav.getAttribute('data-on') || '';
    nav.classList.add('bt');
    nav.innerHTML = TABS.map(function (t) {
      return '<a href="' + t[1] + '" data-k="' + t[0] + '"' + (t[0] === on ? ' class="on" aria-current="page"' : '') + '>' +
        '<i aria-hidden="true">' + t[2] + '</i><span>' + E(EN ? t[4] : t[3]) + '</span></a>';
    }).join('');
  }
  document.querySelectorAll('nav.tabbar[data-on]').forEach(function (n) { paint(n); navs.push(n); });
  if (navs.length) document.body.classList.add('tabbed');

  var BTabs = window.BTabs = {
    badge: function (k, n) {
      navs.forEach(function (nav) {
        var a = nav.querySelector('a[data-k="' + k + '"]'); if (!a) return;
        var b = a.querySelector('.tb-badge');
        if (!n) { if (b) b.remove(); return; }
        if (!b) { b = document.createElement('span'); b.className = 'tb-badge'; a.appendChild(b); }
        b.textContent = n > 99 ? '99+' : String(n);
      });
    }
  };

  // 위브가 받은 전화 중 아직 안 본 것 → 🤖 위브 탭에 숫자
  try {
    if (navs.length && window.AL && AL.sb) {
      AL.sb.rpc('sec_unseen').then(function (r) {
        var d = r && r.data; var n = d && (d.n || 0);
        if (n) BTabs.badge('weve', n);
      }, function () {});
    }
  } catch (e) {}
})();
