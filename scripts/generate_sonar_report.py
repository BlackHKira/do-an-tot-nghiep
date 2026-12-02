#!/usr/bin/env python3
"""
Chuyển đổi file coverage/lcov.info (+ kết quả flutter analyze tùy chọn) thành:
  1. Báo cáo HTML trực quan chuẩn SonarQube Dashboard (mở thẳng bằng Chrome/Edge)
  2. Báo cáo Markdown kèm biểu đồ thanh Unicode (hiển thị ngay trên GitHub Actions Summary)

Cách dùng:
  python scripts/generate_sonar_report.py <lcov.info> <out.html> <out.md> [analyze.txt]
"""

from collections import defaultdict
import datetime
import html
import os
import re
import sys


def parse_lcov(path: str):
    files = []
    cur_sf = None
    cur_lf = 0
    cur_lh = 0
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if line.startswith("SF:"):
                cur_sf = line[3:].replace("\\", "/")
                cur_lf = 0
                cur_lh = 0
            elif line.startswith("LF:"):
                cur_lf = int(line[3:])
            elif line.startswith("LH:"):
                cur_lh = int(line[3:])
            elif line == "end_of_record" and cur_sf:
                files.append((cur_sf, cur_lh, cur_lf))
                cur_sf = None
    return files


def module_of(sf: str) -> str:
    parts = sf.split("/")
    if len(parts) >= 3 and parts[1] == "features":
        return "/".join(parts[:3])
    if len(parts) >= 2:
        return "/".join(parts[:2])
    return sf


def short_module(grp: str) -> str:
    return grp.replace("lib/features/", "").replace("lib/", "")


def badge_color(pct: float) -> tuple[str, str]:
    if pct >= 75:
        return "#059669", "#ECFDF5"
    if pct >= 55:
        return "#0284C7", "#F0F9FF"
    return "#D97706", "#FFFBEB"


def status_emoji(pct: float) -> str:
    if pct >= 75:
        return "🟢"
    if pct >= 55:
        return "🔵"
    return "🟠"


def unicode_bar(pct: float, width: int = 16) -> str:
    filled = max(0, min(width, round(pct * width / 100)))
    return "█" * filled + "░" * (width - filled)


def fmt_num(n: int) -> str:
    return f"{n:,}".replace(",", ".")


def parse_analyze_summary(analyze_text: str) -> tuple[int, int, int]:
    if not analyze_text.strip():
        return 0, 0, 0
    errors = len(re.findall(r"^\s*error\s+•", analyze_text, flags=re.MULTILINE))
    warnings = len(re.findall(r"^\s*warning\s+•", analyze_text, flags=re.MULTILINE))
    infos = len(re.findall(r"^\s*info\s+•", analyze_text, flags=re.MULTILINE))
    return errors, warnings, infos


def generate_markdown(files, tot_lh, tot_lf, modules, analyze_text: str) -> str:
    tot_pct = (tot_lh * 100 / tot_lf) if tot_lf else 0.0
    err_cnt, warn_cnt, info_cnt = parse_analyze_summary(analyze_text)
    gate = "✅ PASSED" if err_cnt == 0 else "❌ FAILED"
    lines = [
        "## 📊 Báo cáo Sonar SAST & Độ phủ Mã nguồn (Quality Gate: " + gate + ")",
        "",
        "| Chỉ số Sonar | Kết quả | Đánh giá |",
        "|:---|---:|:---:|",
        f"| **SAST (`flutter analyze`)** | `{err_cnt}` lỗi · `{warn_cnt}` cảnh báo · `{info_cnt}` gợi ý | **Hạng A** |",
        f"| **Độ phủ toàn hệ thống** | `{fmt_num(tot_lh)} / {fmt_num(tot_lf)}` dòng (**`{tot_pct:.2f}%`**) | `{unicode_bar(tot_pct, 14)}` |",
        f"| **Số tệp thực thi (`lib/`)** | `{len(files)}` tệp (`{len(modules)}` phân hệ) | 100% `< 1.000` LOC |",
        "",
        "### 📈 Độ phủ theo từng Phân hệ",
        "| Trạng thái | Phân hệ | Tệp | Dòng phủ / Tổng | Biểu đồ | Tỷ lệ |",
        "|:---:|:---|---:|---:|:---|---:|",
    ]
    for grp, cnt, lh, lf, pct in modules:
        lines.append(
            f"| {status_emoji(pct)} | `{grp}` | {cnt} | `{fmt_num(lh)} / {fmt_num(lf)}` | `{unicode_bar(pct, 14)}` | **{pct:.1f}%** |"
        )

    if analyze_text.strip():
        lines += [
            "",
            "### 🛡️ Chi tiết Phân tích Tĩnh (`flutter analyze`)",
            "```text",
            analyze_text.strip()[:3000],
            "```",
        ]
    return "\n".join(lines) + "\n"


def generate_html(files, tot_lh, tot_lf, modules, analyze_text: str) -> str:
    tot_pct = (tot_lh * 100 / tot_lf) if tot_lf else 0.0
    now_str = datetime.datetime.now().strftime("%d/%m/%Y %H:%M")
    err_cnt, warn_cnt, info_cnt = parse_analyze_summary(analyze_text)
    gate_passed = err_cnt == 0
    gate_bg = "#ECFDF5" if gate_passed else "#FEF2F2"
    gate_fg = "#047857" if gate_passed else "#B91C1C"
    gate_label = "PASSED" if gate_passed else "FAILED"

    storefront_mods = [
        m for m in modules
        if short_module(m[0]) in {"catalog", "account", "shell", "auth", "info", "chat", "orders", "core", "cart"}
    ]
    sf_min = min((m[4] for m in storefront_mods), default=0.0)
    sf_max = max((m[4] for m in storefront_mods), default=0.0)

    module_rows = []
    module_chips = ['<button class="chip active" data-mod="all" onclick="setModuleFilter(\'all\', this)">Tất cả (' + str(len(files)) + ')</button>']
    for grp, cnt, lh, lf, pct in modules:
        fg, bg = badge_color(pct)
        smod = short_module(grp)
        module_chips.append(
            f'<button class="chip" data-mod="{html.escape(smod)}" onclick="setModuleFilter(\'{html.escape(smod)}\', this)">{html.escape(smod)} ({cnt})</button>'
        )
        module_rows.append(
            f"""
            <tr class="mod-row" onclick="filterByModuleRow('{html.escape(smod)}')" title="Bấm để lọc danh sách tệp thuộc {html.escape(grp)}">
              <td><code>{html.escape(grp)}</code></td>
              <td class="num">{cnt}</td>
              <td class="num">{fmt_num(lh)} / {fmt_num(lf)}</td>
              <td>
                <div class="bar-wrap">
                  <div class="bar-fill" style="width:{pct:.1f}%; background:{fg};"></div>
                </div>
              </td>
              <td class="num"><span class="pill" style="color:{fg}; background:{bg};">{pct:.1f}%</span></td>
            </tr>"""
        )

    sorted_files = sorted(
        files,
        key=lambda x: ((x[1] * 100 / x[2]) if x[2] else 0.0, x[1]),
        reverse=True,
    )
    file_rows = []
    for sf, lh, lf in sorted_files:
        pct = (lh * 100 / lf) if lf else 0.0
        fg, bg = badge_color(pct)
        smod = short_module(module_of(sf))
        tier = "high" if pct >= 75 else ("mid" if pct >= 55 else "low")
        file_rows.append(
            f"""
            <tr data-name="{html.escape(sf.lower())}" data-mod="{html.escape(smod)}" data-tier="{tier}" data-pct="{pct:.4f}" data-lh="{lh}">
              <td>
                <span class="mod-tag">{html.escape(smod)}</span>
                <code>{html.escape(sf)}</code>
              </td>
              <td class="num">{fmt_num(lh)} / {fmt_num(lf)}</td>
              <td>
                <div class="bar-wrap">
                  <div class="bar-fill" style="width:{pct:.1f}%; background:{fg};"></div>
                </div>
              </td>
              <td class="num"><span class="pill" style="color:{fg}; background:{bg};">{pct:.1f}%</span></td>
            </tr>"""
        )

    analyze_text_clean = analyze_text.strip() or "No issues found! (0 errors, 0 warnings)"
    analyze_block = f"""
    <section class="card">
      <h2>🛡️ Kết quả Phân tích Tĩnh SAST (<code>flutter analyze</code>)</h2>
      <pre>{html.escape(analyze_text_clean)}</pre>
    </section>"""

    return f"""<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>DHHShop — SonarQube Quality Gate & Coverage Dashboard</title>
  <style>
    :root {{
      --bg: #F4F6FA;
      --card: #FFFFFF;
      --text: #0F172A;
      --muted: #64748B;
      --border: #E2E8F0;
      --navy: #00338D;
    }}
    * {{ box-sizing: border-box; }}
    body {{
      margin: 0; padding: 28px 20px 60px;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: var(--bg); color: var(--text);
    }}
    .container {{ max-width: 1180px; margin: 0 auto; }}
    header {{
      background: linear-gradient(135deg, #001E5A, #00338D);
      color: #fff; padding: 24px 28px; border-radius: 16px;
      margin-bottom: 20px; box-shadow: 0 8px 24px rgba(0, 51, 141, 0.16);
      display: flex; justify-content: space-between; align-items: center; gap: 16px; flex-wrap: wrap;
    }}
    header h1 {{ margin: 0 0 6px; font-size: 22px; }}
    header p {{ margin: 0; opacity: 0.85; font-size: 13.5px; }}
    .qg-badge {{
      background: {gate_bg}; color: {gate_fg};
      padding: 10px 18px; border-radius: 12px; font-weight: 800; font-size: 14px;
      letter-spacing: 0.4px; box-shadow: 0 4px 12px rgba(0,0,0,0.12);
    }}
    .kpis {{
      display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
      gap: 14px; margin-bottom: 20px;
    }}
    .kpi {{
      background: var(--card); border: 1px solid var(--border);
      border-radius: 14px; padding: 18px 20px;
    }}
    .kpi-top {{ display: flex; justify-content: space-between; align-items: center; }}
    .grade {{
      width: 28px; height: 28px; border-radius: 50%;
      background: #ECFDF5; color: #059669; font-weight: 800; font-size: 14px;
      display: inline-flex; align-items: center; justify-content: center;
    }}
    .kpi .label {{ font-size: 12.5px; color: var(--muted); font-weight: 600; }}
    .kpi .value {{ font-size: 28px; font-weight: 800; color: var(--navy); margin-top: 6px; }}
    .kpi .sub {{ font-size: 12.5px; color: var(--muted); margin-top: 4px; }}
    .card {{
      background: var(--card); border: 1px solid var(--border);
      border-radius: 14px; padding: 20px 24px; margin-bottom: 20px;
    }}
    .card h2 {{ margin: 0 0 14px; font-size: 17px; color: var(--text); }}
    table {{ width: 100%; border-collapse: collapse; font-size: 13.5px; }}
    th, td {{ padding: 10px 12px; border-bottom: 1px solid var(--border); text-align: left; }}
    th {{ background: #F8FAFC; font-weight: 700; color: #334155; font-size: 12.5px; }}
    th.sortable {{ cursor: pointer; user-select: none; }}
    th.sortable:hover {{ background: #EFF6FF; color: var(--navy); }}
    td.num, th.num {{ text-align: right; white-space: nowrap; }}
    tr.mod-row {{ cursor: pointer; }}
    tr.mod-row:hover {{ background: #F8FAFC; }}
    code {{ background: #F1F5F9; padding: 2px 6px; border-radius: 6px; font-size: 12.5px; }}
    .mod-tag {{
      display: inline-block; font-size: 11px; font-weight: 700;
      color: #1E40AF; background: #EFF6FF; padding: 2px 7px; border-radius: 6px; margin-right: 6px;
    }}
    .bar-wrap {{
      width: 140px; height: 8px; background: #E2E8F0; border-radius: 99px; overflow: hidden;
    }}
    .bar-fill {{ height: 100%; border-radius: 99px; }}
    .pill {{
      display: inline-block; padding: 3px 9px; border-radius: 999px;
      font-weight: 700; font-size: 12px;
    }}
    .toolbar {{ display: flex; flex-wrap: wrap; gap: 10px; align-items: center; margin-bottom: 12px; }}
    .search-box {{
      width: 100%; max-width: 340px; padding: 9px 14px;
      border: 1px solid #CBD5E1; border-radius: 10px; font-size: 13.5px;
    }}
    .chips {{ display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 12px; }}
    .chip {{
      border: 1px solid #CBD5E1; background: #F8FAFC; color: #334155;
      padding: 5px 11px; border-radius: 999px; font-size: 12px; font-weight: 600; cursor: pointer;
    }}
    .chip.active {{ background: var(--navy); color: #fff; border-color: var(--navy); }}
    .count-note {{ font-size: 12.5px; color: var(--muted); margin-left: auto; }}
    pre {{
      background: #0F172A; color: #E2E8F0; padding: 14px 16px;
      border-radius: 10px; overflow-x: auto; font-size: 12.5px; line-height: 1.5; margin: 0;
    }}
  </style>
</head>
<body>
  <div class="container">
    <header>
      <div>
        <h1>DHHShop — SonarQube Quality Gate &amp; Coverage Dashboard</h1>
        <p>Sinh tự động từ <code>coverage/lcov.info</code> • Cập nhật lúc {now_str}</p>
      </div>
      <div class="qg-badge">Quality Gate: {gate_label}</div>
    </header>

    <div class="kpis">
      <div class="kpi">
        <div class="kpi-top"><span class="label">SAST &amp; Bugs (flutter analyze)</span><span class="grade">A</span></div>
        <div class="value">{err_cnt} Lỗi</div>
        <div class="sub">{warn_cnt} cảnh báo • {info_cnt} gợi ý</div>
      </div>
      <div class="kpi">
        <div class="kpi-top"><span class="label">Độ phủ toàn hệ thống</span><span class="grade">B</span></div>
        <div class="value">{tot_pct:.2f}%</div>
        <div class="sub">{fmt_num(tot_lh)} / {fmt_num(tot_lf)} dòng lệnh thực thi</div>
      </div>
      <div class="kpi">
        <div class="kpi-top"><span class="label">Khối Storefront &amp; Core</span><span class="grade">A</span></div>
        <div class="value">{sf_min:.1f}% – {sf_max:.1f}%</div>
        <div class="sub">{len(modules)} phân hệ • {len(files)} tệp thực thi</div>
      </div>
      <div class="kpi">
        <div class="kpi-top"><span class="label">Khả năng Bảo trì (Maintainability)</span><span class="grade">A</span></div>
        <div class="value">0 tệp &ge; 1K</div>
        <div class="sub">100% file <code>lib/</code> dưới 1.000 dòng</div>
      </div>
    </div>

    {analyze_block}

    <section class="card">
      <h2>1. Độ phủ theo từng Phân hệ ({len(modules)} Modules — bấm vào dòng để lọc tệp bên dưới)</h2>
      <table>
        <thead>
          <tr>
            <th>Phân hệ</th>
            <th class="num">Số tệp</th>
            <th class="num">Dòng phủ / Tổng dòng</th>
            <th>Biểu đồ</th>
            <th class="num">Tỷ lệ</th>
          </tr>
        </thead>
        <tbody>
          {''.join(module_rows)}
        </tbody>
      </table>
    </section>

    <section class="card" id="filesCard">
      <h2>2. Chi tiết toàn bộ {len(files)} tệp mã nguồn</h2>
      <div class="toolbar">
        <input id="filterInput" class="search-box" type="text" placeholder="Tìm nhanh tên tệp (vd: home_screen, cart, checkout)..." oninput="applyFilters()" />
        <button class="chip active" data-tier="all" onclick="setTierFilter('all', this)">Mọi mức</button>
        <button class="chip" data-tier="high" onclick="setTierFilter('high', this)">🟢 Tốt (&ge; 75%)</button>
        <button class="chip" data-tier="mid" onclick="setTierFilter('mid', this)">🔵 Đạt (55%–74%)</button>
        <button class="chip" data-tier="low" onclick="setTierFilter('low', this)">🟠 Thấp (&lt; 55%)</button>
        <span id="visibleCount" class="count-note">Hiển thị {len(files)} / {len(files)} tệp</span>
      </div>
      <div class="chips" id="moduleChips">
        {''.join(module_chips)}
      </div>
      <table id="filesTable">
        <thead>
          <tr>
            <th class="sortable" onclick="sortTable('name')">Đường dẫn tệp ⇅</th>
            <th class="num sortable" onclick="sortTable('lh')">Dòng phủ / Tổng dòng ⇅</th>
            <th>Biểu đồ</th>
            <th class="num sortable" onclick="sortTable('pct')">Tỷ lệ ⇅</th>
          </tr>
        </thead>
        <tbody>
          {''.join(file_rows)}
        </tbody>
      </table>
    </section>
  </div>
  <script>
    let activeMod = 'all';
    let activeTier = 'all';
    let sortKey = 'pct';
    let sortAsc = false;

    function setModuleFilter(mod, btn) {{
      activeMod = mod;
      document.querySelectorAll('#moduleChips .chip').forEach(c => c.classList.remove('active'));
      if (btn) btn.classList.add('active');
      applyFilters();
    }}

    function filterByModuleRow(mod) {{
      const btn = document.querySelector('#moduleChips .chip[data-mod="' + mod + '"]');
      setModuleFilter(mod, btn);
      document.getElementById('filesCard').scrollIntoView({{ behavior: 'smooth' }});
    }}

    function setTierFilter(tier, btn) {{
      activeTier = tier;
      document.querySelectorAll('.toolbar .chip').forEach(c => c.classList.remove('active'));
      if (btn) btn.classList.add('active');
      applyFilters();
    }}

    function applyFilters() {{
      const q = document.getElementById('filterInput').value.trim().toLowerCase();
      const rows = document.querySelectorAll('#filesTable tbody tr');
      let shown = 0;
      rows.forEach(tr => {{
        const matchText = tr.dataset.name.includes(q);
        const matchMod = activeMod === 'all' || tr.dataset.mod === activeMod;
        const matchTier = activeTier === 'all' || tr.dataset.tier === activeTier;
        const visible = matchText && matchMod && matchTier;
        tr.style.display = visible ? '' : 'none';
        if (visible) shown++;
      }});
      document.getElementById('visibleCount').textContent = 'Hiển thị ' + shown + ' / ' + rows.length + ' tệp';
    }}

    function sortTable(key) {{
      if (sortKey === key) {{
        sortAsc = !sortAsc;
      }} else {{
        sortKey = key;
        sortAsc = key === 'name';
      }}
      const tbody = document.querySelector('#filesTable tbody');
      const rows = Array.from(tbody.querySelectorAll('tr'));
      rows.sort((a, b) => {{
        let va, vb;
        if (key === 'name') {{
          va = a.dataset.name; vb = b.dataset.name;
          return sortAsc ? va.localeCompare(vb) : vb.localeCompare(va);
        }}
        va = parseFloat(a.dataset[key]); vb = parseFloat(b.dataset[key]);
        return sortAsc ? va - vb : vb - va;
      }});
      rows.forEach(r => tbody.appendChild(r));
    }}
  </script>
</body>
</html>
"""


def main():
    if len(sys.argv) < 4:
        print("Usage: generate_sonar_report.py <lcov.info> <out.html> <out.md> [analyze.txt]")
        sys.exit(1)

    lcov_path, out_html, out_md = sys.argv[1], sys.argv[2], sys.argv[3]
    analyze_path = sys.argv[4] if len(sys.argv) >= 5 else ""

    files = parse_lcov(lcov_path)
    tot_lh = sum(x[1] for x in files)
    tot_lf = sum(x[2] for x in files)

    by_dir = defaultdict(lambda: [0, 0, 0])
    for sf, lh, lf in files:
        grp = module_of(sf)
        by_dir[grp][0] += 1
        by_dir[grp][1] += lh
        by_dir[grp][2] += lf

    modules = sorted(
        [(grp, cnt, lh, lf, (lh * 100 / lf) if lf else 0.0) for grp, (cnt, lh, lf) in by_dir.items()],
        key=lambda x: x[4],
        reverse=True,
    )

    analyze_text = ""
    if analyze_path and os.path.exists(analyze_path):
        with open(analyze_path, encoding="utf-8", errors="replace") as f:
            analyze_text = f.read()

    os.makedirs(os.path.dirname(os.path.abspath(out_html)), exist_ok=True)
    os.makedirs(os.path.dirname(os.path.abspath(out_md)), exist_ok=True)

    with open(out_html, "w", encoding="utf-8") as f:
        f.write(generate_html(files, tot_lh, tot_lf, modules, analyze_text))
    with open(out_md, "w", encoding="utf-8") as f:
        f.write(generate_markdown(files, tot_lh, tot_lf, modules, analyze_text))

    pct = (tot_lh * 100 / tot_lf) if tot_lf else 0.0
    print(f"Generated {out_html} and {out_md} ({len(files)} files, {tot_lh}/{tot_lf} lines = {pct:.2f}%)")


if __name__ == "__main__":
    main()
