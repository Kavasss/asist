(() => {
  const S = window.STORE, P = window.PRODUCTS;
  const $ = (s) => document.querySelector(s);
  const money = (n) => n.toFixed(2).replace(".", ",") + " " + S.currency;
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

  document.title = S.name;
  $("#logo").innerHTML = S.logo ? `<img src="${esc(S.logo)}" alt="${esc(S.name)}">` : `<span class="logo-text">${esc(S.name)}</span>`;
  $("#copy").textContent = `© ${new Date().getFullYear()}, ${S.name}`;

  // ---- placeholder garment drawings ----
  function splatter(seed, w, h, x0, y0) {
    const cols = ["#ff3b3b", "#ffd400", "#2ea8ff", "#ffffff", "#3ddc84", "#b06bff"];
    let r = seed, out = "";
    const rnd = () => ((r = (r * 9301 + 49297) % 233280) / 233280);
    for (let i = 0; i < 90; i++)
      out += `<circle cx="${x0 + rnd() * w}" cy="${y0 + rnd() * h}" r="${0.6 + rnd() * 1.8}" fill="${cols[i % cols.length]}" opacity=".85"/>`;
    return out;
  }
  function drawing(p) {
    const seed = [...p.id].reduce((a, c) => a + c.charCodeAt(0), 0);
    if (p.kind === "raglan") {
      return `<svg viewBox="0 0 300 300" xmlns="http://www.w3.org/2000/svg">
        <path d="M110 40 Q150 58 190 40 L250 70 L285 255 L250 262 L222 120 L222 270 L78 270 L78 120 L50 262 L15 255 L50 70 Z" fill="${p.accent}"/>
        <path d="M110 40 Q150 58 190 40 L222 120 L222 270 L78 270 L78 120 Z" fill="${p.color}"/>
        <path d="M110 40 Q150 62 190 40" stroke="${p.accent}" stroke-width="8" fill="none"/>
        <text x="150" y="150" text-anchor="middle" font-family="Permanent Marker,cursive" font-size="30" fill="#fff" transform="rotate(-8 150 150)">${esc(S.name.split(" ")[0])}</text>
      </svg>`;
    }
    return `<svg viewBox="0 0 300 300" xmlns="http://www.w3.org/2000/svg">
      <path d="M105 60 Q105 15 150 12 Q195 15 195 60 L245 85 L282 250 L250 262 L228 150 L228 278 L72 278 L72 150 L50 262 L18 250 L55 85 Z" fill="${p.color}"/>
      <path d="M118 62 Q150 30 182 62 Q170 90 150 92 Q130 90 118 62Z" fill="rgba(0,0,0,.18)"/>
      <path d="M100 210 L200 210 L192 250 L108 250 Z" fill="rgba(0,0,0,.12)"/>
      <line x1="150" y1="92" x2="150" y2="278" stroke="#bbb" stroke-width="2"/>
      <g font-family="Arial Black,Arial" font-weight="900" font-size="30" fill="none" stroke="${p.accent}" stroke-width="2">
        <text x="95" y="140">$$</text><text x="160" y="140">$★</text>
        <text x="95" y="180">★★</text><text x="160" y="180">★★</text>
      </g>
      ${splatter(seed, 220, 200, 40, 75)}
    </svg>`;
  }
  const picture = (p) => (p.image ? `<img src="${esc(p.image)}" alt="${esc(p.title)}" loading="lazy">` : drawing(p));
  const byId = (id) => P.find((p) => p.id === id);

  // ---- views ----
  function renderShop(list = P) {
    $("#view").innerHTML = list.length
      ? `<div class="grid">${list.map((p) => `
          <a class="card" href="#p/${p.id}">
            <div class="img">${picture(p)}</div>
            <h3>${esc(p.title)}</h3>
            <div class="price">${money(p.price)}</div>
          </a>`).join("")}</div>`
      : `<p class="empty">No products found.</p>`;
  }
  function renderInfo() {
    $("#view").innerHTML = `<div style="max-width:720px;margin:0 auto;text-align:center">
      <h1 style="font-weight:400;font-size:32px;margin-bottom:30px">INFO</h1>
      <p style="color:var(--muted);line-height:1.8">${esc(S.info)}</p></div>`;
  }

  // ---- overlays ----
  const overlay = $("#overlay");
  function closeAll() {
    ["#modal", "#drawer", "#search", "#overlay"].forEach((s) => $(s).classList.remove("open"));
    if (location.hash.startsWith("#p/")) history.replaceState(null, "", location.pathname);
  }
  function open(sel) { closeAll(); $(sel).classList.add("open"); overlay.classList.add("open"); }
  overlay.onclick = closeAll;
  document.addEventListener("keydown", (e) => e.key === "Escape" && closeAll());
  document.addEventListener("click", (e) => e.target.closest("[data-close]") && closeAll());

  function showProduct(p) {
    let size = p.sizes[0];
    const m = $("#modal");
    m.innerHTML = `<div class="row"><span></span><button class="close" data-close>×</button></div>
      <div class="pd">
        <div class="img">${picture(p)}</div>
        <div>
          <h2>${esc(p.title)}</h2>
          <div class="price" style="margin-top:14px">${money(p.price)}</div>
          <p>${esc(p.description || "")}</p>
          <div style="font-size:13px;color:var(--muted)">Size</div>
          <div class="sizes">${p.sizes.map((s, i) => `<button class="${i ? "" : "on"}" data-size="${s}">${s}</button>`).join("")}</div>
          <button class="btn ghost" id="add">Add to cart</button>
          <button class="btn" id="buy" style="margin-top:10px">Buy it now</button>
        </div>
      </div>`;
    m.querySelectorAll("[data-size]").forEach((b) => (b.onclick = () => {
      m.querySelectorAll("[data-size]").forEach((x) => x.classList.remove("on"));
      b.classList.add("on"); size = b.dataset.size;
    }));
    m.querySelector("#add").onclick = () => { add(p.id, size); closeAll(); toast("Added to cart"); };
    m.querySelector("#buy").onclick = () => { add(p.id, size); open("#drawer"); };
    open("#modal");
  }

  // ---- cart (saved in localStorage) ----
  let cart = JSON.parse(localStorage.getItem("cart") || "[]").filter((i) => byId(i.id));
  const save = () => { localStorage.setItem("cart", JSON.stringify(cart)); renderCart(); };
  function add(id, size) {
    const it = cart.find((i) => i.id === id && i.size === size);
    it ? it.qty++ : cart.push({ id, size, qty: 1 });
    save();
  }
  function renderCart() {
    const count = cart.reduce((a, i) => a + i.qty, 0);
    const badge = $("#badge"); badge.textContent = count; badge.hidden = !count;
    if (!cart.length) {
      $("#items").innerHTML = `<p class="empty">Your cart is empty</p>`;
      $("#cartFoot").innerHTML = `<button class="btn" data-close>Continue shopping</button>`;
      return;
    }
    $("#items").innerHTML = cart.map((i, n) => {
      const p = byId(i.id);
      return `<div class="item"><div class="thumb">${picture(p)}</div><div>
        <div>${esc(p.title)}</div><div style="color:var(--muted);margin-top:4px">Size: ${i.size} · ${money(p.price)}</div>
        <div class="qty"><button data-dec="${n}">−</button><span>${i.qty}</span><button data-inc="${n}">+</button></div>
      </div></div>`;
    }).join("");
    const total = cart.reduce((a, i) => a + i.qty * byId(i.id).price, 0);
    $("#cartFoot").innerHTML = `<div class="row" style="margin-bottom:16px"><span>Subtotal</span><span>${money(total)}</span></div>
      <button class="btn" id="checkout">Check out</button>`;
    $("#checkout").onclick = () => toast("Connect a payment provider to enable checkout");
  }
  $("#items").addEventListener("click", (e) => {
    const inc = e.target.dataset.inc, dec = e.target.dataset.dec;
    if (inc != null) cart[inc].qty++;
    if (dec != null && --cart[dec].qty <= 0) cart.splice(dec, 1);
    if (inc != null || dec != null) save();
  });
  $("#openCart").onclick = () => open("#drawer");

  // ---- search ----
  $("#openSearch").onclick = () => { open("#search"); setTimeout(() => $("#q").focus(), 50); };
  $("#q").addEventListener("input", (e) => {
    const q = e.target.value.trim().toLowerCase();
    renderShop(P.filter((p) => p.title.toLowerCase().includes(q)));
  });

  function toast(t) { const el = $("#toast"); el.textContent = t; el.classList.add("show"); setTimeout(() => el.classList.remove("show"), 2200); }

  // ---- routing ----
  function route() {
    const h = location.hash;
    if (h === "#info") return renderInfo();
    renderShop();
    if (h.startsWith("#p/")) { const p = byId(h.slice(3)); p && showProduct(p); }
  }
  document.querySelectorAll("[data-page=shop]").forEach((a) => (a.onclick = (e) => { e.preventDefault(); history.pushState(null, "", location.pathname); closeAll(); route(); }));
  window.addEventListener("hashchange", route);
  route(); renderCart();
})();
