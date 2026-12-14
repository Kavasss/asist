"""Генерирует карусель скриншотов для App Store (1320×2868, iPhone 6.9").

Запуск:  python3 make_screens.py   → appstore/screenshots/<lang>/0N.png
Экраны нарисованы в HTML по образцу приложения, с демо-данными.
"""
import math, os, pathlib
import json, subprocess, tempfile

OUT = pathlib.Path(__file__).parent / "screenshots"

PAL = {
    "blue":   dict(bg="#05070E", deep="#0A1233", accent="#3D6BFF", mid="#5B82FF", soft="#7EA0FF", glow="#2DD4BF"),
    "green":  dict(bg="#030A07", deep="#06291D", accent="#10B981", mid="#22C55E", soft="#6EE7B7", glow="#A3E635"),
    "black":  dict(bg="#000000", deep="#141416", accent="#3F3F46", mid="#52525B", soft="#D4D4D8", glow="#71717A"),
    "red":    dict(bg="#0B0405", deep="#2A080D", accent="#E5383B", mid="#F25C54", soft="#FCA5A5", glow="#F97316"),
    "purple": dict(bg="#07050F", deep="#1A0F3A", accent="#8B5CF6", mid="#A78BFA", soft="#C4B5FD", glow="#EC4899"),
}
PIE = ["#5C9BC7", "#9B6BC7", "#CF5E82", "#C9A140", "#7AAB47", "#40B3A8"]

# Валюта и множитель сумм для каждого языка (демо-данные в злотых).
CUR = {"ru": ("₽", 20), "en": ("$", 1), "pl": ("zł", 1), "uk": ("₴", 10)}

T = {
 "ru": dict(
   h=[("Все деньги<br>под контролем", "Доходы и расходы в пару касаний"),
      ("Видно, куда<br>уходят деньги", "Диаграмма и проценты по категориям"),
      ("Финансы бизнеса<br>отдельно", "Прибыль за месяц — сразу"),
      ("Склад в кг<br>и штуках", "Остатки, продажи и списания"),
      ("5 цветовых<br>тем", "Выберите свой стиль")],
   personal="Личные финансы", business="Бизнес", stock="Склад", more="Ещё", tabPersonal="Личное",
   month="Декабрь 2026", income="Доходы", expense="Расходы", net="Итог за период", profit="Прибыль за период",
   balance="Баланс за всё время", bizMoney="Деньги в бизнесе (всего)", btnExp="Расход", btnInc="Доход",
   ops="Операции", byCat="По категориям", spent="Куда потратил", came="Откуда пришло", total="Всего",
   d1="14 декабря, понедельник", d2="13 декабря, воскресенье",
   goods="Товаров", low="Мало", value="Стоимость склада (по закупке)", left="Остатки", lowBadge="Мало на складе",
   search="Поиск товара", kg="кг", pcs="шт",
   cats=dict(food="Продукты", cafe="Кафе и рестораны", home="Жильё и ЖКХ", transport="Транспорт", fun="Развлечения",
             clothes="Одежда и обувь", salary="Зарплата", side="Подработка", sale="Продажа товара", buy="Закупка товара",
             ads="Реклама", services="Услуги", rent="Аренда"),
   prods=["Яблоки", "Картофель", "Мёд", "Грецкие орехи", "Сыр"]),
 "en": dict(
   h=[("Every penny<br>under control", "Log income and expenses in two taps"),
      ("See where your<br>money goes", "Charts and percentages by category"),
      ("Business finances,<br>separately", "Monthly profit at a glance"),
      ("Stock in kg<br>and pieces", "Stock levels, sales and write-offs"),
      ("5 color<br>themes", "Pick your style")],
   personal="Personal finance", business="Business", stock="Stock", more="More", tabPersonal="Personal",
   month="December 2026", income="Income", expense="Expenses", net="Net for period", profit="Profit for period",
   balance="All-time balance", bizMoney="Money in business (total)", btnExp="Expense", btnInc="Income",
   ops="Transactions", byCat="By category", spent="Where I spent", came="Where it came from", total="Total",
   d1="December 14, Monday", d2="December 13, Sunday",
   goods="Products", low="Low", value="Stock value (at cost)", left="Stock levels", lowBadge="Low stock",
   search="Search products", kg="kg", pcs="pcs",
   cats=dict(food="Groceries", cafe="Cafés and restaurants", home="Housing and utilities", transport="Transport",
             fun="Entertainment", clothes="Clothes and shoes", salary="Salary", side="Side job", sale="Product sale",
             buy="Product purchase", ads="Advertising", services="Services", rent="Rent"),
   prods=["Apples", "Potatoes", "Honey", "Walnuts", "Cheese"]),
 "pl": dict(
   h=[("Wszystkie pieniądze<br>pod kontrolą", "Przychody i wydatki w dwóch dotknięciach"),
      ("Zobacz, na co<br>idą pieniądze", "Wykres i procenty według kategorii"),
      ("Finanse firmy<br>osobno", "Zysk miesięczny od razu"),
      ("Magazyn w kg<br>i sztukach", "Stany, sprzedaż i odpisy"),
      ("5 motywów<br>kolorystycznych", "Wybierz swój styl")],
   personal="Finanse osobiste", business="Biznes", stock="Magazyn", more="Więcej", tabPersonal="Osobiste",
   month="Grudzień 2026", income="Przychody", expense="Wydatki", net="Bilans za okres", profit="Zysk za okres",
   balance="Saldo za cały czas", bizMoney="Pieniądze w firmie (łącznie)", btnExp="Wydatek", btnInc="Przychód",
   ops="Operacje", byCat="Według kategorii", spent="Na co wydałem", came="Skąd przyszło", total="Razem",
   d1="14 grudnia, poniedziałek", d2="13 grudnia, niedziela",
   goods="Towary", low="Mało", value="Wartość magazynu (wg zakupu)", left="Stany", lowBadge="Mało w magazynie",
   search="Szukaj towaru", kg="kg", pcs="szt.",
   cats=dict(food="Spożywcze", cafe="Kawiarnie i restauracje", home="Mieszkanie i media", transport="Transport",
             fun="Rozrywka", clothes="Ubrania i buty", salary="Wynagrodzenie", side="Dorabianie", sale="Sprzedaż towaru",
             buy="Zakup towaru", ads="Reklama", services="Usługi", rent="Czynsz"),
   prods=["Jabłka", "Ziemniaki", "Miód", "Orzechy włoskie", "Ser"]),
 "uk": dict(
   h=[("Усі гроші<br>під контролем", "Доходи й витрати у два дотики"),
      ("Видно, куди<br>йдуть гроші", "Діаграма й відсотки за категоріями"),
      ("Фінанси бізнесу<br>окремо", "Прибуток за місяць — одразу"),
      ("Склад у кг<br>і штуках", "Залишки, продажі й списання"),
      ("5 колірних<br>тем", "Оберіть свій стиль")],
   personal="Особисті фінанси", business="Бізнес", stock="Склад", more="Ще", tabPersonal="Особисте",
   month="Грудень 2026", income="Доходи", expense="Витрати", net="Підсумок за період", profit="Прибуток за період",
   balance="Баланс за весь час", bizMoney="Гроші в бізнесі (усього)", btnExp="Витрата", btnInc="Дохід",
   ops="Операції", byCat="За категоріями", spent="Куди витратив", came="Звідки надійшло", total="Усього",
   d1="14 грудня, понеділок", d2="13 грудня, неділя",
   goods="Товарів", low="Мало", value="Вартість складу (за закупівлею)", left="Залишки", lowBadge="Мало на складі",
   search="Пошук товару", kg="кг", pcs="шт",
   cats=dict(food="Продукти", cafe="Кафе й ресторани", home="Житло й комуналка", transport="Транспорт",
             fun="Розваги", clothes="Одяг і взуття", salary="Зарплата", side="Підробіток", sale="Продаж товару",
             buy="Закупівля товару", ads="Реклама", services="Послуги", rent="Оренда"),
   prods=["Яблука", "Картопля", "Мед", "Волоські горіхи", "Сир"]),
}

ICON = dict(food="🛒", cafe="🍽️", home="🏠", transport="🚌", fun="🎉", clothes="👕", salary="💼", side="🧑‍💻",
            sale="🛍️", buy="📥", ads="📣", services="🛠️", rent="🏬")


def money(v, lang, sign=""):
    cur, k = CUR[lang]
    v = v * k
    if lang == "en":
        s = f"{v:,.2f}".rstrip("0").rstrip(".")
    else:
        s = f"{v:,.2f}".rstrip("0").rstrip(".").replace(",", " ").replace(".", ",")
    return f"{sign}{s} {cur}"


def qty(v, lang):
    s = f"{v:,.3f}".rstrip("0").rstrip(".")
    return s if lang == "en" else s.replace(",", " ").replace(".", ",")


SVG = {
 "person": '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="currentColor"/><circle cx="12" cy="9.5" r="3.6" fill="#000" opacity=".55"/><path d="M5.5 18.5c1.5-2.6 3.8-3.8 6.5-3.8s5 1.2 6.5 3.8" fill="#000" opacity=".55"/></svg>',
 "brief": '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="M9 7V5.5A1.5 1.5 0 0 1 10.5 4h3A1.5 1.5 0 0 1 15 5.5V7M3 12.5h18"/></svg>',
 "box": '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><path d="M12 3 20 7.5v9L12 21l-8-4.5v-9z"/><path d="M4 7.5 12 12l8-4.5M12 12v9"/></svg>',
 "gear": '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="3.2"/><path d="M12 2.8v2.4M12 18.8v2.4M2.8 12h2.4M18.8 12h2.4M5.5 5.5l1.7 1.7M16.8 16.8l1.7 1.7M5.5 18.5l1.7-1.7M16.8 7.2l1.7-1.7"/><circle cx="12" cy="12" r="6.4"/></svg>',
}


def css(p):
    return f"""
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:440px;height:956px;overflow:hidden;font-family:Inter,'Noto Color Emoji',sans-serif;color:#fff;
 background:{p['bg']};-webkit-font-smoothing:antialiased}}
.slide{{position:absolute;inset:0;overflow:hidden;
 background:radial-gradient(circle at 10% 0%,{p['accent']}88,transparent 55%),
  radial-gradient(circle at 100% 70%,{p['glow']}44,transparent 50%),
  linear-gradient(180deg,{p['deep']},{p['bg']} 70%)}}
.head{{position:absolute;top:58px;left:0;right:0;text-align:center;padding:0 24px}}
.head h1{{font-family:'Inter Display',Inter;font-weight:800;font-size:40px;line-height:1.08;letter-spacing:-.8px}}
.head p{{margin-top:12px;font-size:17px;color:#ffffffb8;font-weight:500}}
.phone{{position:absolute;left:50%;top:232px;width:356px;height:760px;margin-left:-178px;border-radius:58px;
 background:#111;padding:9px;box-shadow:0 0 0 2px #2a2a2e,0 30px 80px #000c,0 0 120px {p['accent']}55}}
.screen{{position:relative;width:338px;height:742px;border-radius:50px;overflow:hidden}}
.inner{{position:absolute;left:0;top:0;width:390px;height:856px;transform:scale(.8667);transform-origin:0 0}}
"""


def screen_css(p):
    return f"""
.app{{position:absolute;inset:0;background:{p['bg']};font-size:16px;overflow:hidden}}
.app:before{{content:"";position:absolute;inset:0;
 background:radial-gradient(circle at 5% 0%,{p['accent']}61,transparent 52%),
 radial-gradient(circle at 90% 25%,{p['deep']}e6,transparent 50%),
 radial-gradient(circle at 95% 100%,{p['glow']}29,transparent 50%)}}
.sb{{position:relative;height:54px;display:flex;justify-content:space-between;align-items:center;padding:14px 34px 0 46px;
 font-weight:600;font-size:17px}}
.island{{position:absolute;left:50%;top:11px;width:124px;height:36px;margin-left:-62px;background:#000;border-radius:20px}}
.sbi{{display:flex;gap:6px;align-items:center}}
.bat{{width:27px;height:13px;border:1.5px solid #ffffffaa;border-radius:4px;padding:1.5px}}
.bat i{{display:block;height:100%;width:80%;background:#fff;border-radius:1.5px}}
.content{{position:relative;padding:0 16px}}
.lt{{font-size:34px;font-weight:700;letter-spacing:-.5px;margin:6px 4px 12px}}
.card{{background:#ffffff0e;border:1px solid #ffffff17;border-radius:22px;padding:14px;margin-bottom:14px}}
.per{{display:flex;justify-content:space-between;align-items:center;font-weight:600;padding:2px 4px 12px}}
.per b{{color:{p['soft']};font-size:20px;font-weight:600}}
.row2{{display:flex;gap:10px;margin-bottom:10px}}
.sc{{flex:1;border-radius:16px;padding:12px 14px}}
.sc small{{display:flex;align-items:center;gap:6px;font-size:12px;color:#ffffff8c}}
.sc small i{{width:6px;height:6px;border-radius:3px;display:inline-block}}
.sc div{{font-size:20px;font-weight:700;margin-top:4px;white-space:nowrap}}
.bal{{display:flex;justify-content:space-between;font-size:15px;color:#ffffff99;padding:6px 2px 12px;border-bottom:1px solid #ffffff17;margin-bottom:14px}}
.bal b{{color:#fff}}
.btns{{display:flex;gap:12px}}
.btn{{flex:1;border-radius:14px;padding:13px 0;text-align:center;font-weight:600;font-size:17px;display:flex;justify-content:center;gap:9px;align-items:center}}
.btn i{{width:22px;height:22px;border-radius:11px;background:#fff;color:#000;font-style:normal;font-weight:800;font-size:17px;line-height:21px}}
.seg{{display:flex;background:#ffffff14;border-radius:10px;padding:2px;font-size:14px;font-weight:500}}
.seg span{{flex:1;text-align:center;padding:7px 0;border-radius:8px;color:#ffffffcc}}
.seg span.on{{background:#ffffff38;color:#fff;font-weight:600}}
.dh{{font-size:13px;color:#ffffff80;text-transform:uppercase;margin:4px 6px 8px;letter-spacing:.2px}}
.er{{display:flex;align-items:center;gap:12px;padding:9px 0;border-bottom:1px solid #ffffff12}}
.er:last-child{{border-bottom:none}}
.er .ic{{width:40px;height:40px;border-radius:20px;background:#ffffff17;display:flex;align-items:center;justify-content:center;font-size:21px}}
.er .nm{{flex:1}} .er .nm small{{display:block;font-size:12px;color:#ffffff80;margin-top:1px}}
.er .am{{font-weight:700}}
.tabs{{position:absolute;left:14px;right:14px;bottom:30px;height:72px;border-radius:22px;background:{p['bg']}cc;
 border:1px solid #ffffff1c;backdrop-filter:blur(20px);display:flex;padding:6px}}
.tab{{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;font-size:11px;font-weight:600;color:#ffffff8c;border-radius:16px}}
.tab svg{{width:24px;height:24px}}
.tab.on{{color:#fff;background:linear-gradient(180deg,{p['accent']}cc,{p['accent']}66);box-shadow:0 0 18px {p['accent']}88;border:1px solid #ffffff30}}
.tiles{{display:flex;gap:10px;margin-bottom:10px}}
.tile{{flex:1;background:#ffffff0e;border:1px solid #ffffff17;border-radius:16px;padding:12px 14px}}
.tile small{{font-size:12px;color:#ffffff8c}} .tile div{{font-size:22px;font-weight:700;margin-top:3px}}
.srch{{background:#ffffff14;border-radius:11px;padding:9px 12px;color:#ffffff70;font-size:16px;margin:0 4px 12px;display:flex;gap:8px}}
.pr{{display:flex;align-items:center;padding:11px 0;border-bottom:1px solid #ffffff12}}
.pr:last-child{{border-bottom:none}}
.pr .nm{{flex:1;font-weight:600;font-size:17px}}
.pr .nm small{{display:block;font-weight:400;font-size:13px;color:#ffffff80;margin-top:2px}}
.pr .nm em{{font-style:normal;font-size:12px;color:#FFB547;font-weight:600;display:block;margin-top:3px}}
.pr .q{{font-weight:700;font-size:17px}}
.bars{{display:flex;flex-direction:column;gap:8px}}
.bar{{position:relative;height:46px;border-radius:14px;overflow:hidden;background:#ffffff0f;border:1px solid #ffffff14;
 display:flex;align-items:center;padding:0 12px;gap:10px;font-weight:500}}
.bar .fill{{position:absolute;left:0;top:0;bottom:0;opacity:.85}}
.bar > span{{position:relative}}
.bar .n{{flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}}
.bar .pc{{width:44px;text-align:right}} .bar .v{{min-width:84px;text-align:right}}
"""


def status_bar():
    return """<div class="sb"><span>9:41</span><div class="island"></div><div class="sbi">
<svg width="18" height="12" viewBox="0 0 18 12" fill="#fff"><rect x="0" y="8" width="3" height="4" rx="1"/><rect x="5" y="5.5" width="3" height="6.5" rx="1"/><rect x="10" y="3" width="3" height="9" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></svg>
<svg width="16" height="12" viewBox="0 0 16 12" fill="#fff"><path d="M8 2.2c2.4 0 4.6.9 6.2 2.5l1.3-1.4C13.5 1.3 10.9.2 8 .2S2.5 1.3.5 3.3l1.3 1.4C3.4 3.1 5.6 2.2 8 2.2zm0 3.6c1.4 0 2.7.5 3.7 1.4l1.3-1.4C11.6 4.6 9.9 3.8 8 3.8s-3.6.8-5 2l1.3 1.4c1-.9 2.3-1.4 3.7-1.4zM8 9.4l2.2-2.3C9.6 6.6 8.8 6.3 8 6.3s-1.6.3-2.2.8z"/></svg>
<div class="bat"><i></i></div></div></div>"""


def tabbar(t, on):
    items = [("person", t["tabPersonal"]), ("brief", t["business"]), ("box", t["stock"]), ("gear", t["more"])]
    return '<div class="tabs">' + "".join(
        f'<div class="tab{" on" if i == on else ""}">{SVG[ic]}<span>{lbl}</span></div>' for i, (ic, lbl) in enumerate(items)
    ) + "</div>"


def summary(t, lang, inc, exp, bal, biz=False):
    net = inc - exp
    green, pink = "#34D399", "#FF5C7A"
    def sc(title, val, col):
        return (f'<div class="sc" style="background:linear-gradient(135deg,{col}29,#ffffff0e);border:1px solid {col}40">'
                f'<small><i style="background:{col};box-shadow:0 0 6px {col}"></i>{title}</small><div>{val}</div></div>')
    return f"""<div class="card">
<div class="per"><span style="color:#ffffff99">‹</span><b>{t['month']}</b><span style="color:#ffffff99">›</span></div>
<div class="row2">{sc(t['income'], money(inc, lang), green)}{sc(t['expense'], money(exp, lang), pink)}</div>
<div class="row2">{sc(t['profit'] if biz else t['net'], money(net, lang, '+'), green)}</div>
<div class="bal"><span>{t['bizMoney'] if biz else t['balance']}</span><b>{money(bal, lang)}</b></div>
<div class="btns"><div class="btn" style="background:linear-gradient(90deg,var(--a),var(--m));box-shadow:0 6px 22px var(--a)">
<i>−</i>{t['btnExp']}</div><div class="btn" style="background:linear-gradient(90deg,#10B981,#2DD4BF);box-shadow:0 6px 22px #10B98188">
<i>+</i>{t['btnInc']}</div></div></div>"""


def entries(t, lang, day, rows):
    h = f'<div class="dh">{day}</div><div class="card" style="padding:4px 14px">'
    for key, amt, note in rows:
        col = "#34D399" if amt > 0 else "#fff"
        sign = "+" if amt > 0 else "−"
        nt = f"<small>{note}</small>" if note else ""
        h += (f'<div class="er"><div class="ic">{ICON[key]}</div><div class="nm">{t["cats"][key]}{nt}</div>'
              f'<div class="am" style="color:{col}">{money(abs(amt), lang, sign)}</div></div>')
    return h + "</div>"


def screen_personal(t, lang):
    return f"""<div class="content"><div class="lt">{t['personal']}</div>
{summary(t, lang, 8450, 5230, 23880)}
<div class="card" style="padding:10px"><div class="seg"><span class="on">{t['ops']}</span><span>{t['byCat']}</span></div></div>
{entries(t, lang, t['d1'], [("food", -186.4, ""), ("cafe", -64, ""), ("salary", 7200, "")])}
{entries(t, lang, t['d2'], [("transport", -45, ""), ("fun", -120, "")])}
</div>{tabbar(t, 0)}"""


def pie_svg(vals):
    tot = sum(vals); a = -math.pi / 2; out = []
    for i, v in enumerate(vals):
        b = a + v / tot * 2 * math.pi
        x1, y1 = 100 + 100 * math.cos(a), 100 + 100 * math.sin(a)
        x2, y2 = 100 + 100 * math.cos(b), 100 + 100 * math.sin(b)
        large = 1 if b - a > math.pi else 0
        out.append(f'<path d="M100 100L{x1:.2f} {y1:.2f}A100 100 0 {large} 1 {x2:.2f} {y2:.2f}Z" fill="{PIE[i]}" stroke="#fff" stroke-width="1.6"/>')
        a = b
    return out


def screen_categories(t, lang):
    data = [("home", 1650), ("food", 1480), ("clothes", 740), ("cafe", 560), ("transport", 420), ("fun", 380)]
    tot = sum(v for _, v in data)
    paths = pie_svg([v for _, v in data])
    # подписи на крупных секторах
    a = -math.pi / 2; labels = ""
    for i, (k, v) in enumerate(data):
        f = v / tot; mid = a + f * math.pi
        if f >= 0.1:
            x, y = 100 + 62 * math.cos(mid), 100 + 62 * math.sin(mid)
            name = t["cats"][k].split(" ")[0]
            labels += f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="middle" dominant-baseline="middle" font-size="11" font-weight="600" fill="#fff" style="paint-order:stroke" stroke="#0004" stroke-width="2">{name}</text>'
        a += f * 2 * math.pi
    bars = ""
    pcs = [round(v / tot * 100) for _, v in data]
    for i, (k, v) in enumerate(data):
        bars += (f'<div class="bar"><div class="fill" style="width:{max(4, v / tot * 100):.1f}%;background:{PIE[i]}"></div>'
                 f'<span>{ICON[k]}</span><span class="n">{t["cats"][k]}</span><span class="pc">{pcs[i]}%</span>'
                 f'<span class="v">{money(v, lang)}</span></div>')
    return f"""<div class="content"><div class="lt">{t['personal']}</div>
<div class="card" style="padding:10px"><div class="seg"><span>{t['ops']}</span><span class="on">{t['byCat']}</span></div></div>
<div class="card"><div class="seg" style="margin-bottom:14px"><span class="on">{t['spent']}</span><span>{t['came']}</span></div>
<div style="text-align:center;font-size:12px;color:#ffffff8c">{t['total']}</div>
<div style="text-align:center;font-size:24px;font-weight:700;margin:2px 0 12px">{money(tot, lang)}</div>
<svg viewBox="0 0 200 200" width="196" height="196" style="display:block;margin:0 auto 16px;filter:drop-shadow(0 6px 12px #0007)">{''.join(paths)}{labels}</svg>
<div class="bars">{bars}</div></div></div>{tabbar(t, 0)}"""


def screen_business(t, lang):
    return f"""<div class="content"><div class="lt">{t['business']}</div>
{summary(t, lang, 24000, 11160, 38520, biz=True)}
<div class="card" style="padding:10px"><div class="seg"><span class="on">{t['ops']}</span><span>{t['byCat']}</span></div></div>
{entries(t, lang, t['d1'], [("sale", 1280, ""), ("buy", -2450, ""), ("ads", -450, ""), ("services", 600, "")])}
{entries(t, lang, t['d2'], [("sale", 940, ""), ("rent", -1800, "")])}
</div>{tabbar(t, 1)}"""


def screen_stock(t, lang):
    P = t["prods"]
    items = [(P[0], 124.5, "kg", 4.2, False), (P[1], 310, "kg", 1.6, False), (P[2], 46, "pcs", 28, False),
             (P[3], 3.2, "kg", 36, True), (P[4], 58.7, "kg", 31, False)]
    rows = ""
    for name, q, u, price, low in items:
        unit = t[u]
        lowh = f'<em>⚠︎ {t["lowBadge"]}</em>' if low else ""
        col = "#FFB547" if low else "#fff"
        rows += (f'<div class="pr"><div class="nm">{name}<small>≈ {money(q * price, lang)}</small>{lowh}</div>'
                 f'<div class="q" style="color:{col}">{qty(q, lang)} {unit}</div></div>')
    return f"""<div class="content"><div class="lt">{t['stock']}</div>
<div class="srch"><span>⌕</span>{t['search']}</div>
<div class="tiles"><div class="tile"><small>{t['goods']}</small><div style="color:var(--s)">8</div></div>
<div class="tile"><small>{t['low']}</small><div style="color:#FFB547">1</div></div></div>
<div class="tile" style="margin-bottom:14px"><small>{t['value']}</small><div>{money(18450, lang)}</div></div>
<div class="dh">{t['left']}</div><div class="card" style="padding:2px 14px">{rows}</div>
</div>{tabbar(t, 2)}"""


def phone(inner_html, p, style=""):
    return f"""<div class="phone" style="{style}"><div class="screen"><div class="inner">
<div class="app" style="--a:{p['accent']};--m:{p['mid']};--s:{p['soft']}">{status_bar()}{inner_html}</div>
</div></div></div>"""


def page(lang, idx):
    t = T[lang]
    p = PAL["blue"] if idx != 4 else PAL["purple"]
    title, sub = t["h"][idx]
    head = f'<div class="head"><h1>{title}</h1><p>{sub}</p></div>'
    if idx < 4:
        body = phone([screen_personal, screen_categories, screen_business, screen_stock][idx](t, lang), p)
        styles = css(p) + screen_css(p)
    else:
        # три телефона в разных темах
        styles = css(p)
        body = ""
        q = PAL["purple"]
        styles += screen_css(q)
        body = phone(screen_personal(t, lang), q, "top:262px")
        # точки-темы
        dots = "".join(f'<span style="width:30px;height:30px;border-radius:15px;display:inline-block;margin:0 7px;'
                       f'background:radial-gradient(circle at 30% 30%,{v["soft"]},{v["accent"]} 60%,{v["deep"]});'
                       f'box-shadow:0 0 14px {v["accent"]}aa;border:2px solid #ffffff55"></span>' for v in PAL.values())
        head = f'<div class="head"><h1>{title}</h1><p>{sub}</p><div style="margin-top:18px">{dots}</div></div>'
    return f"<!doctype html><html><head><meta charset='utf-8'><style>{styles}</style></head><body><div class='slide'>{head}{body}</div></body></html>"


RENDER_JS = """
const { chromium } = require('playwright');
const jobs = JSON.parse(require('fs').readFileSync(process.argv[2], 'utf8'));
(async () => {
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: 440, height: 956 }, deviceScaleFactor: 3 });
  for (const [html, png] of jobs) {
    await pg.goto('file://' + html);
    await pg.waitForTimeout(150);
    await pg.screenshot({ path: png });
  }
  await b.close();
})();
"""


def main():
    tmp = pathlib.Path(tempfile.mkdtemp())
    jobs = []
    for lang in T:
        d = OUT / lang
        d.mkdir(parents=True, exist_ok=True)
        for i in range(5):
            html = tmp / f"{lang}-{i}.html"
            html.write_text(page(lang, i), encoding="utf-8")
            jobs.append([str(html), str(d / f"0{i + 1}.png")])
    (tmp / "jobs.json").write_text(json.dumps(jobs))
    (tmp / "render.js").write_text(RENDER_JS)
    subprocess.run(["node", str(tmp / "render.js"), str(tmp / "jobs.json")], check=True,
                   env={**os.environ, "NODE_PATH": subprocess.run(["npm", "root", "-g"], capture_output=True, text=True).stdout.strip()})
    from PIL import Image  # PNG → JPEG: App Store принимает оба, JPEG в 6 раз меньше
    for _, png in jobs:
        Image.open(png).convert("RGB").save(png[:-4] + ".jpg", quality=92, optimize=True)
        os.remove(png)
    print("done", OUT)


if __name__ == "__main__":
    main()
