# Публикация «Кошелька» в App Store с подпиской

## 0. Что уже готово в коде
- Подписка «Кошелёк Pro» (StoreKit 2): бесплатно — «Личное», по подписке — «Бизнес», «Склад», выгрузка в Excel.
- Товары подписки (ID должны совпасть **точно**):
  | Product ID | Срок | Цена | Пробный период |
  |---|---|---|---|
  | `com.egorkasatkin.koshelek.pro.monthly` | 1 месяц | 9,99 zł | 1 неделя бесплатно |
  | `com.egorkasatkin.koshelek.pro.yearly`  | 1 год   | 74,99 zł | 1 неделя бесплатно |
- Bundle ID: `com.egorkasatkin.koshelek`.
- Файл `Koshelek.storekit` — тестовые покупки прямо в Xcode, без денег и без аккаунта разработчика.
- Политика конфиденциальности и поддержка: https://claude.ai/artifact/WzS3Yny8Ur4nHuXkbDRwRb (сделайте ссылку публичной: «Поделиться» → доступ по ссылке).

## 1. Аккаунт разработчика ($99/год)
https://developer.apple.com/programs/enroll/ → Individual → оплата. Ждать 1–2 дня.

## 2. Договор и выплаты
App Store Connect (https://appstoreconnect.apple.com) → **Business** → Paid Apps Agreement → банк + налоговая форма W-8BEN.
Отдельно подайте заявку в **App Store Small Business Program** (комиссия 15% вместо 30%).

## 3. Создать приложение в App Store Connect
Apps → ＋ → New App:
- Platform: iOS · Name: уникальное, например **«Кошелёк: деньги и склад»** · Primary language: Russian
- Bundle ID: `com.egorkasatkin.koshelek` · SKU: `koshelek1`

## 4. Создать подписки
App → **Monetization → Subscriptions** → Subscription Group «Koshelek Pro» → две подписки с ID из таблицы выше.
Для каждой: срок, цена (Польша 9,99 / 74,99 zł, остальные страны Apple пересчитает), локализация (название и описание на русском),
скриншот экрана оплаты (для проверки), **Introductory Offer → Free → 1 week**.

## 5. Карточка приложения
- Subtitle: «Учёт денег, бизнеса и склада»
- Category: Finance · Age rating: 4+
- Privacy Policy URL и Support URL: ссылка из п. 0
- App Privacy → **Data Not Collected**
- Скриншоты 6,9" (iPhone 16/17 Pro Max): в Xcode запустите симулятор iPhone Pro Max, наполните примерами, ⌘S — сохраняет скриншот.
- Описание:

> Простой учёт денег и товаров в одном приложении.
>
> ЛИЧНЫЕ ФИНАНСЫ — бесплатно
> • Доходы и расходы по понятным категориям: продукты, жильё, транспорт, здоровье, зарплата, подработка…
> • Сводка за месяц и разбивка «куда потратил / откуда пришло» в процентах
>
> КОШЕЛЁК PRO
> • Бизнес: приходы, расходы и прибыль по категориям
> • Склад в килограммах и штуках: приход, продажа, списание, остатки
> • Продажи и закупки сразу попадают в финансы бизнеса
> • Подсветка товаров, которых мало, стоимость склада
> • Выгрузка в Excel
>
> Без регистрации и рекламы. Все данные хранятся только на вашем iPhone.
>
> Подписка продлевается автоматически, если не отменить её за 24 часа до конца периода. Условия: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

- Keywords: `учет,расходы,доходы,бюджет,финансы,склад,остатки,бизнес,магазин,товары,кг,продажи`

## 6. Отправить сборку
В Xcode: вверху выбрать **Any iOS Device** → меню **Product → Archive** → в окне Organizer **Distribute App → App Store Connect → Upload**.
Через 10–30 минут сборка появится в App Store Connect → вкладка версии → Build → выбрать её.
Там же в разделе **In-App Purchases and Subscriptions** отметьте обе подписки, чтобы они ушли на проверку вместе с приложением.

## 7. Проверка Apple
**Add for Review → Submit**. Обычно 1–3 дня. В «Notes for reviewer» можно написать:
«Личный раздел бесплатный. Разделы Бизнес и Склад открываются подпиской Кошелёк Pro (вкладка Ещё → Подписка). Регистрация не нужна.»

## Тест подписки до публикации
- В Xcode (файл Koshelek.storekit уже подключён) — нажмите ▶︎, «Открыть с Pro» → покупка без денег.
  Меню Debug → StoreKit → Manage Transactions — удалить покупку и проверить заново.
- После создания подписок в App Store Connect — TestFlight или Sandbox-аккаунт (Users and Access → Sandbox).
