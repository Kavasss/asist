// ===== НАСТРОЙКИ МАГАЗИНА =====
// Поменяйте название, валюту и товары здесь. Остальные файлы трогать не нужно.
window.STORE = {
  name: "YOUR BRAND",          // название бренда (логотип в шапке рисуется из него)
  logo: "",                    // путь к своему логотипу, например "images/logo.png" (если пусто — текстовый логотип)
  currency: "zł PLN",
  info: "Streetwear made in small batches. Shipping across Poland in 1–3 business days, worldwide in 5–10. Returns within 14 days. Contact: hello@example.com",
};

// image: путь к фото товара ("images/hoodie-pink.jpg"). Если пусто — рисуется заглушка
// нужного типа (kind: "hoodie" или "raglan") в цвете color.
window.PRODUCTS = [
  {
    id: "hustle-zip-pink",
    title: "PAINT ZIP HOODIE [BABY PINK]",
    price: 369,
    kind: "hoodie", color: "#f28cb8", accent: "#c9a2f5",
    image: "",
    sizes: ["S", "M", "L", "XL"],
    description: "Heavyweight 450 gsm cotton zip hoodie with puff-print graphics and hand-splattered paint.",
  },
  {
    id: "hustle-zip-green",
    title: "PAINT ZIP HOODIE [DARK GREEN]",
    price: 369,
    kind: "hoodie", color: "#2f5d3e", accent: "#c8d43a",
    image: "",
    sizes: ["S", "M", "L", "XL"],
    description: "Heavyweight 450 gsm cotton zip hoodie with puff-print graphics and hand-splattered paint.",
  },
  {
    id: "dream-raglan-pink",
    title: "LOGO RAGLAN LONGSLEEVE [PINK]",
    price: 179,
    kind: "raglan", color: "#ee7fb0", accent: "#ffffff",
    image: "",
    sizes: ["S", "M", "L", "XL"],
    description: "Long-sleeve raglan tee, 220 gsm cotton, screen-printed logo on the chest.",
  },
];
