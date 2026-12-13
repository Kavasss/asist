import Foundation

/// Языки приложения.
enum Lang: String, CaseIterable, Identifiable {
    case ru, en, pl, uk

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .ru: return "Русский"
        case .en: return "English"
        case .pl: return "Polski"
        case .uk: return "Українська"
        }
    }

    var flag: String {
        switch self {
        case .ru: return "🇷🇺"
        case .en: return "🇬🇧"
        case .pl: return "🇵🇱"
        case .uk: return "🇺🇦"
        }
    }

    var locale: Locale {
        switch self {
        case .ru: return Locale(identifier: "ru_RU")
        case .en: return Locale(identifier: "en_US")
        case .pl: return Locale(identifier: "pl_PL")
        case .uk: return Locale(identifier: "uk_UA")
        }
    }

    /// Номер столбца в таблице переводов (русский — ключ).
    fileprivate var column: Int {
        switch self {
        case .ru: return 0
        case .en: return 1
        case .pl: return 2
        case .uk: return 3
        }
    }
}

enum L10n {
    private(set) static var lang: Lang = systemDefault

    /// Язык телефона, если он поддерживается; иначе английский.
    static var systemDefault: Lang {
        for id in Locale.preferredLanguages {
            let code = String(id.prefix(2))
            if let l = Lang(rawValue: code) { return l }
        }
        return .en
    }

    static func set(_ l: Lang) {
        guard l != lang || !applied else { return }
        lang = l
        applied = true
        Fmt.applyLocale(l.locale)
    }
    private static var applied = false

    static func text(_ ru: String) -> String {
        guard lang != .ru, let row = table[ru] else { return ru }
        return row[lang.column - 1]
    }

    enum Unit { case day, month, year }

    /// «7 дней», «1 month», «2 miesiące», «5 років».
    static func count(_ n: Int, _ unit: Unit) -> String {
        let forms: [String]
        switch (lang, unit) {
        case (.ru, .day): forms = ["день", "дня", "дней"]
        case (.ru, .month): forms = ["месяц", "месяца", "месяцев"]
        case (.ru, .year): forms = ["год", "года", "лет"]
        case (.uk, .day): forms = ["день", "дні", "днів"]
        case (.uk, .month): forms = ["місяць", "місяці", "місяців"]
        case (.uk, .year): forms = ["рік", "роки", "років"]
        case (.pl, .day): forms = ["dzień", "dni", "dni"]
        case (.pl, .month): forms = ["miesiąc", "miesiące", "miesięcy"]
        case (.pl, .year): forms = ["rok", "lata", "lat"]
        case (.en, .day): forms = ["day", "days", "days"]
        case (.en, .month): forms = ["month", "months", "months"]
        case (.en, .year): forms = ["year", "years", "years"]
        }
        let m10 = n % 10, m100 = n % 100
        let idx: Int
        switch lang {
        case .en:
            idx = n == 1 ? 0 : 1
        case .pl:
            if n == 1 { idx = 0 }
            else if (2...4).contains(m10) && !(12...14).contains(m100) { idx = 1 }
            else { idx = 2 }
        case .ru, .uk:
            if m10 == 1 && m100 != 11 { idx = 0 }
            else if (2...4).contains(m10) && !(12...14).contains(m100) { idx = 1 }
            else { idx = 2 }
        }
        return "\(n) \(forms[idx])"
    }

    /// Русский текст → [English, Polski, Українська].
    private static let table: [String: [String]] = {
        var t: [String: [String]] = [:]
        for line in raw.split(separator: "\n") {
            let cols = line.components(separatedBy: "\t")
            if cols.count == 4 { t[cols[0]] = Array(cols[1...]) }
        }
        return t
    }()

    private static let raw = #"""
Всего	Total	Razem	Усього
Тип	Type	Typ	Тип
Расход	Expense	Wydatek	Витрата
Доход	Income	Przychód	Дохід
На что потрачено	Spent on	Na co wydano	На що витрачено
Откуда пришло	Where it came from	Skąd przyszło	Звідки надійшло
Дата	Date	Data	Дата
Комментарий	Note	Komentarz	Коментар
Удалить запись	Delete entry	Usuń wpis	Видалити запис
Запись создана со склада. Удаление не меняет остаток товара.	This entry was created from the warehouse. Deleting it does not change the stock.	Wpis utworzony z magazynu. Usunięcie nie zmienia stanu towaru.	Запис створено зі складу. Видалення не змінює залишок товару.
Новый расход	New expense	Nowy wydatek	Нова витрата
Новый доход	New income	Nowy przychód	Новий дохід
Запись	Entry	Wpis	Запис
Отмена	Cancel	Anuluj	Скасувати
Сохранить	Save	Zapisz	Зберегти
Готово	Done	Gotowe	Готово
Удалить запись?	Delete this entry?	Usunąć wpis?	Видалити запис?
Удалить	Delete	Usuń	Видалити
Вид	View	Widok	Вигляд
Операции	Transactions	Operacje	Операції
По категориям	By category	Według kategorii	За категоріями
Личные финансы	Personal finance	Finanse osobiste	Особисті фінанси
Бизнес	Business	Biznes	Бізнес
Доходы	Income	Przychody	Доходи
Расходы	Expenses	Wydatki	Витрати
Прибыль за период	Profit for period	Zysk za okres	Прибуток за період
Итог за период	Net for period	Bilans za okres	Підсумок за період
Деньги в бизнесе (всего)	Money in business (total)	Pieniądze w firmie (łącznie)	Гроші в бізнесі (усього)
Баланс за всё время	All-time balance	Saldo za cały czas	Баланс за весь час
Пока нет записей. Нажмите «Расход» или «Доход», чтобы добавить.	No entries yet. Tap “Expense” or “Income” to add one.	Brak wpisów. Naciśnij „Wydatek” lub „Przychód”, aby dodać.	Записів ще немає. Натисніть «Витрата» або «Дохід», щоб додати.
Куда ушли деньги	Where the money went	Na co poszły pieniądze	Куди пішли гроші
Куда потратил	Where I spent	Na co wydałem	Куди витратив
Откуда пришли	Where it came from	Skąd przyszły	Звідки надійшли
Нет данных за этот период	No data for this period	Brak danych za ten okres	Немає даних за цей період
Текущий месяц	This month	Bieżący miesiąc	Поточний місяць
За всё время	All time	Cały czas	За весь час
Доходы и расходы по категориям, сводка за месяц и разбивка «куда потратил / откуда пришло».	Income and expenses by category, a monthly summary and a “where it went / where it came from” breakdown.	Przychody i wydatki według kategorii, podsumowanie miesiąca i podział „na co wydano / skąd przyszło”.	Доходи й витрати за категоріями, підсумок за місяць і розподіл «куди витратив / звідки надійшло».
Приходы и расходы бизнеса по категориям, прибыль за месяц и деньги в обороте.	Business income and expenses by category, monthly profit and money in circulation.	Przychody i wydatki firmy według kategorii, zysk miesięczny i pieniądze w obrocie.	Доходи й витрати бізнесу за категоріями, прибуток за місяць і гроші в обороті.
Склад	Stock	Magazyn	Склад
Товары в кг и шт: приход, продажа, списание и остатки. Продажи сразу попадают в финансы бизнеса.	Products in kg and pcs: receipts, sales, write-offs and stock levels. Sales go straight into business finance.	Towary w kg i szt.: przyjęcia, sprzedaż, odpisy i stany. Sprzedaż od razu trafia do finansów firmy.	Товари в кг і шт: надходження, продаж, списання й залишки. Продажі одразу потрапляють у фінанси бізнесу.
7 дней бесплатно	7 days free	7 dni za darmo	7 днів безкоштовно
Кошелёк Pro	Koshelek Pro	Koshelek Pro	Гаманець Pro
Попробуйте всё бесплатно. Отменить можно в любой момент до конца пробного периода.	Try everything for free. Cancel any time before the trial ends.	Wypróbuj wszystko za darmo. Możesz anulować w dowolnym momencie przed końcem okresu próbnego.	Спробуйте все безкоштовно. Скасувати можна будь-коли до кінця пробного періоду.
Выберите подписку, чтобы продолжить	Choose a subscription to continue	Wybierz subskrypcję, aby kontynuować	Оберіть підписку, щоб продовжити
от %@/мес	from %@/mo	od %@/mies.	від %@/міс
Доходы и расходы по категориям, сводка за месяц	Income and expenses by category, monthly summary	Przychody i wydatki według kategorii, podsumowanie miesiąca	Доходи й витрати за категоріями, підсумок за місяць
Приходы, расходы и прибыль	Income, expenses and profit	Przychody, wydatki i zysk	Доходи, витрати й прибуток
Склад в кг и шт	Stock in kg and pcs	Magazyn w kg i szt.	Склад у кг і шт
Приход, продажа, списание и остатки	Receipts, sales, write-offs and stock	Przyjęcia, sprzedaż, odpisy i stany	Надходження, продаж, списання й залишки
Выгрузка в Excel	Export to Excel	Eksport do Excela	Вивантаження в Excel
Все записи и склад одним файлом	All entries and stock in one file	Wszystkie wpisy i magazyn w jednym pliku	Усі записи й склад одним файлом
Не удалось загрузить цены. Проверьте интернет.	Couldn't load prices. Check your connection.	Nie udało się pobrać cen. Sprawdź internet.	Не вдалося завантажити ціни. Перевірте інтернет.
Повторить	Retry	Ponów	Повторити
Год	Year	Rok	Рік
Месяц	Month	Miesiąc	Місяць
%@ в месяц	%@ per month	%@ miesięcznie	%@ на місяць
в год	per year	rocznie	на рік
в месяц	per month	miesięcznie	на місяць
Восстановить покупки	Restore purchases	Przywróć zakupy	Відновити покупки
Это ваша подписка	This is your plan	To Twoja subskrypcja	Це ваша підписка
Перейти на «Всё включено»	Upgrade to “All inclusive”	Przejdź na „Wszystko w cenie”	Перейти на «Усе включено»
Начать 7 дней бесплатно	Start 7 days free	Zacznij 7 dni za darmo	Почати 7 днів безкоштовно
Оформить подписку	Subscribe	Wykup subskrypcję	Оформити підписку
%@ бесплатно, затем %@ %@. Отменить можно в любой момент.	%@ free, then %@ %@. Cancel any time.	%@ za darmo, potem %@ %@. Możesz anulować w każdej chwili.	%@ безкоштовно, потім %@ %@. Скасувати можна будь-коли.
%@ %@. Отменить можно в любой момент.	%@ %@. Cancel any time.	%@ %@. Możesz anulować w każdej chwili.	%@ %@. Скасувати можна будь-коли.
Подписка продлевается автоматически, если не отменить её как минимум за 24 часа до конца текущего периода, включая пробный. Оплата списывается с вашего Apple ID. Управлять подпиской и отменить её можно в настройках Apple ID.	The subscription renews automatically unless cancelled at least 24 hours before the end of the current period, including the trial. Payment is charged to your Apple ID. You can manage or cancel it in your Apple ID settings.	Subskrypcja odnawia się automatycznie, jeśli nie anulujesz jej co najmniej 24 godziny przed końcem bieżącego okresu, także próbnego. Płatność jest pobierana z Twojego Apple ID. Subskrypcją możesz zarządzać i anulować ją w ustawieniach Apple ID.	Підписка подовжується автоматично, якщо не скасувати її щонайменше за 24 години до кінця поточного періоду, зокрема пробного. Оплата списується з вашого Apple ID. Керувати підпискою й скасувати її можна в налаштуваннях Apple ID.
Конфиденциальность	Privacy	Prywatność	Конфіденційність
Условия использования	Terms of Use	Warunki korzystania	Умови використання
Потом от %@ в месяц	Then from %@ per month	Potem od %@ miesięcznie	Потім від %@ на місяць
Личное	Personal	Osobiste	Особисте
Всё включено	All inclusive	Wszystko w cenie	Усе включено
Личные доходы и расходы	Personal income and expenses	Osobiste przychody i wydatki	Особисті доходи й витрати
Личное, бизнес, склад и Excel	Personal, business, stock and Excel	Osobiste, biznes, magazyn i Excel	Особисте, бізнес, склад і Excel
Покупка не прошла проверку Apple. Попробуйте ещё раз.	The purchase failed Apple's verification. Please try again.	Zakup nie przeszedł weryfikacji Apple. Spróbuj ponownie.	Покупка не пройшла перевірку Apple. Спробуйте ще раз.
Покупка ожидает подтверждения (например, «Попросить купить»).	The purchase is awaiting approval (for example, “Ask to Buy”).	Zakup czeka na zatwierdzenie (np. „Poproś o zakup”).	Покупка очікує підтвердження (наприклад, «Попросити купити»).
Активная подписка на этом Apple ID не найдена.	No active subscription found for this Apple ID.	Nie znaleziono aktywnej subskrypcji dla tego Apple ID.	Активну підписку для цього Apple ID не знайдено.
Оформление	Appearance	Wygląd	Оформлення
Язык и валюта	Language and currency	Język i waluta	Мова й валюта
Язык	Language	Język	Мова
Валюта	Currency	Waluta	Валюта
Категории	Categories	Kategorie	Категорії
Личное — расходы	Personal — expenses	Osobiste — wydatki	Особисте — витрати
Личное — доходы	Personal — income	Osobiste — przychody	Особисте — доходи
Бизнес — расходы	Business — expenses	Biznes — wydatki	Бізнес — витрати
Бизнес — доходы	Business — income	Biznes — przychody	Бізнес — доходи
Сохранить резервную копию	Save a backup	Zapisz kopię zapasową	Зберегти резервну копію
Восстановить из копии	Restore from backup	Przywróć z kopii	Відновити з копії
Выгрузить в Excel (CSV)	Export to Excel (CSV)	Eksportuj do Excela (CSV)	Вивантажити в Excel (CSV)
Данные	Data	Dane	Дані
Все данные хранятся только на этом iPhone. Делайте резервную копию (например, в «Файлы» → iCloud Drive), чтобы не потерять их при смене телефона.	All data is stored only on this iPhone. Make a backup (for example, to Files → iCloud Drive) so you don't lose it when you change phones.	Wszystkie dane są przechowywane tylko na tym iPhonie. Rób kopię zapasową (np. w Pliki → iCloud Drive), aby nie stracić ich przy zmianie telefonu.	Усі дані зберігаються лише на цьому iPhone. Робіть резервну копію (наприклад, у «Файли» → iCloud Drive), щоб не втратити їх під час зміни телефона.
Удалить все данные	Delete all data	Usuń wszystkie dane	Видалити всі дані
Записей	Entries	Wpisy	Записів
Товаров	Products	Towary	Товарів
Версия	Version	Wersja	Версія
Политика конфиденциальности	Privacy Policy	Polityka prywatności	Політика конфіденційності
Ещё	More	Więcej	Ще
Данные восстановлены	Data restored	Dane przywrócone	Дані відновлено
Удалить все записи, товары и историю склада?	Delete all entries, products and stock history?	Usunąć wszystkie wpisy, towary i historię magazynu?	Видалити всі записи, товари й історію складу?
Удалить всё	Delete everything	Usuń wszystko	Видалити все
Это нельзя отменить. Сначала сохраните резервную копию.	This can't be undone. Save a backup first.	Tego nie można cofnąć. Najpierw zapisz kopię zapasową.	Цю дію не можна скасувати. Спершу збережіть резервну копію.
Подписка «%@»	“%@” plan	Subskrypcja „%@”	Підписка «%@»
 · пробный период	 · free trial	 · okres próbny	 · пробний період
Продлится %@	Renews %@	Odnowi się %@	Подовжиться %@
Действует до %@	Active until %@	Ważna do %@	Діє до %@
Перейти на «Всё включено» — бизнес и склад	Upgrade to “All inclusive” — business and stock	Przejdź na „Wszystko w cenie” — biznes i magazyn	Перейти на «Усе включено» — бізнес і склад
Управлять подпиской	Manage subscription	Zarządzaj subskrypcją	Керувати підпискою
Личное — или всё включено: бизнес, склад, Excel	Personal, or all inclusive: business, stock, Excel	Osobiste lub wszystko w cenie: biznes, magazyn, Excel	Особисте або все включено: бізнес, склад, Excel
Подписка	Subscription	Subskrypcja	Підписка
Ошибка: %@	Error: %@	Błąd: %@	Помилка: %@
Смахните влево, чтобы удалить. Записи удалённой категории останутся как «Без категории».	Swipe left to delete. Entries from a deleted category will stay as “Uncategorized”.	Przesuń w lewo, aby usunąć. Wpisy z usuniętej kategorii pozostaną jako „Bez kategorii”.	Проведіть ліворуч, щоб видалити. Записи видаленої категорії залишаться як «Без категорії».
Новая категория	New category	Nowa kategoria	Нова категорія
Название	Name	Nazwa	Назва
Добавить	Add	Dodaj	Додати
Дата;Раздел;Тип;Категория;Сумма;Комментарий	Date;Section;Type;Category;Amount;Note	Data;Sekcja;Typ;Kategoria;Kwota;Komentarz	Дата;Розділ;Тип;Категорія;Сума;Коментар
Товар;Ед.;Остаток;Средняя цена закупки;Стоимость остатка	Product;Unit;Stock;Avg. purchase price;Stock value	Towar;J.m.;Stan;Śr. cena zakupu;Wartość stanu	Товар;Од.;Залишок;Середня ціна закупівлі;Вартість залишку
Мало	Low	Mało	Мало
Стоимость склада (по закупке)	Stock value (at cost)	Wartość magazynu (wg zakupu)	Вартість складу (за закупівлею)
Остатки	Stock levels	Stany	Залишки
Склад пуст. Нажмите «+», чтобы добавить товар.	The warehouse is empty. Tap “+” to add a product.	Magazyn jest pusty. Naciśnij „+”, aby dodać towar.	Склад порожній. Натисніть «+», щоб додати товар.
Ничего не найдено	Nothing found	Nic nie znaleziono	Нічого не знайдено
Поиск товара	Search products	Szukaj towaru	Пошук товару
Мало на складе	Low stock	Mało w magazynie	Мало на складі
Товар удалён	Product deleted	Towar usunięty	Товар видалено
Остаток	In stock	Stan	Залишок
Мало на складе (минимум %@ %@)	Low stock (minimum %@ %@)	Mało w magazynie (minimum %@ %@)	Мало на складі (мінімум %@ %@)
Сводка	Summary	Podsumowanie	Підсумок
Пришло всего	Received in total	Przyjęto łącznie	Надійшло всього
Продано	Sold	Sprzedano	Продано
Списано	Written off	Odpisano	Списано
Средняя цена закупки	Average purchase price	Średnia cena zakupu	Середня ціна закупівлі
Стоимость остатка	Stock value	Wartość stanu	Вартість залишку
Выручка от продаж	Sales revenue	Przychód ze sprzedaży	Виручка від продажу
История	History	Historia	Історія
Движений пока нет	No movements yet	Brak ruchów	Рухів ще немає
Изменить товар	Edit product	Edytuj towar	Змінити товар
Удалить товар	Delete product	Usuń towar	Видалити товар
Удалить «%@» и всю историю движений?	Delete “%@” and its entire movement history?	Usunąć „%@” i całą historię ruchów?	Видалити «%@» і всю історію рухів?
Записи в финансах бизнеса останутся.	Entries in business finance will be kept.	Wpisy w finansach firmy pozostaną.	Записи у фінансах бізнесу залишаться.
Название товара	Product name	Nazwa towaru	Назва товару
Единица измерения	Unit	Jednostka miary	Одиниця виміру
Килограммы (кг)	Kilograms (kg)	Kilogramy (kg)	Кілограми (кг)
Штуки (шт)	Pieces (pcs)	Sztuki (szt.)	Штуки (шт)
Минимальный остаток	Minimum stock	Minimalny stan	Мінімальний залишок
Когда остаток опустится до этого значения, товар подсветится как «мало на складе». Можно оставить пустым.	When stock drops to this level, the product is highlighted as “low stock”. You can leave it empty.	Gdy stan spadnie do tej wartości, towar zostanie oznaczony jako „mało w magazynie”. Można zostawić puste.	Коли залишок опуститься до цього значення, товар підсвітиться як «мало на складі». Можна залишити порожнім.
Начальный остаток	Opening stock	Stan początkowy	Початковий залишок
Цена закупки за 1 %@	Purchase price per 1 %@	Cena zakupu za 1 %@	Ціна закупівлі за 1 %@
Уже есть на складе?	Already in stock?	Już jest w magazynie?	Уже є на складі?
Начальный остаток запишется как приход без записи в финансах.	Opening stock is recorded as a receipt without a finance entry.	Stan początkowy zostanie zapisany jako przyjęcie bez wpisu w finansach.	Початковий залишок запишеться як надходження без запису у фінансах.
Новый товар	New product	Nowy towar	Новий товар
Товар	Product	Towar	Товар
Для штучного товара укажите целое число	Enter a whole number for items sold by the piece	Dla towaru na sztuki podaj liczbę całkowitą	Для штучного товару вкажіть ціле число
На складе только %@ %@	Only %@ %@ in stock	W magazynie tylko %@ %@	На складі лише %@ %@
Операция	Operation	Operacja	Операція
Количество	Quantity	Ilość	Кількість
Цена продажи за 1 %@	Sale price per 1 %@	Cena sprzedaży za 1 %@	Ціна продажу за 1 %@
Сумма	Amount	Kwota	Сума
Сейчас на складе: %@ %@	Now in stock: %@ %@	Obecnie w magazynie: %@ %@	Зараз на складі: %@ %@
Записать расход «Закупка товара»	Record expense “Product purchase”	Zapisz wydatek „Zakup towaru”	Записати витрату «Закупівля товару»
Записать доход «Продажа товара»	Record income “Product sale”	Zapisz przychód „Sprzedaż towaru”	Записати дохід «Продаж товару»
Сумма автоматически попадёт во вкладку «Бизнес».	The amount will automatically appear in the “Business” tab.	Kwota automatycznie trafi do zakładki „Biznes”.	Сума автоматично потрапить у вкладку «Бізнес».
Причина (испорчен, брак…)	Reason (spoiled, defective…)	Powód (zepsuty, wada…)	Причина (зіпсований, брак…)
Комментарий (поставщик, клиент…)	Note (supplier, customer…)	Komentarz (dostawca, klient…)	Коментар (постачальник, клієнт…)
Приход	Receipt	Przyjęcie	Надходження
Продажа	Sale	Sprzedaż	Продаж
Списание	Write-off	Odpis	Списання
Без категории	Uncategorized	Bez kategorii	Без категорії
кг	kg	kg	кг
шт	pcs	szt.	шт
Продукты	Groceries	Spożywcze	Продукти
Кафе и рестораны	Cafés and restaurants	Kawiarnie i restauracje	Кафе й ресторани
Жильё и ЖКХ	Housing and utilities	Mieszkanie i media	Житло й комуналка
Транспорт	Transport	Transport	Транспорт
Авто и бензин	Car and fuel	Auto i paliwo	Авто й пальне
Связь и интернет	Phone and internet	Telefon i internet	Зв'язок та інтернет
Здоровье	Health	Zdrowie	Здоров'я
Одежда и обувь	Clothes and shoes	Ubrania i buty	Одяг і взуття
Красота и уход	Beauty and care	Uroda i pielęgnacja	Краса й догляд
Развлечения	Entertainment	Rozrywka	Розваги
Подписки	Subscriptions	Subskrypcje	Підписки
Подарки	Gifts	Prezenty	Подарунки
Образование	Education	Edukacja	Освіта
Дети	Kids	Dzieci	Діти
Питомцы	Pets	Zwierzęta	Домашні тварини
Путешествия	Travel	Podróże	Подорожі
Кредиты и долги	Loans and debts	Kredyty i długi	Кредити й борги
Другое	Other	Inne	Інше
Зарплата	Salary	Wynagrodzenie	Зарплата
Подработка	Side job	Dorabianie	Підробіток
Из бизнеса	From business	Z firmy	З бізнесу
Проценты и вклады	Interest and deposits	Odsetki i lokaty	Відсотки й вклади
Вернули долг	Debt repaid to me	Zwrot długu	Повернули борг
Кэшбэк	Cashback	Cashback	Кешбек
Пособия и выплаты	Benefits and payments	Zasiłki i świadczenia	Допомоги й виплати
Продажа товара	Product sale	Sprzedaż towaru	Продаж товару
Услуги	Services	Usługi	Послуги
Предоплата	Prepayment	Przedpłata	Передоплата
Вложения в бизнес	Investment in business	Inwestycje w firmę	Вкладення в бізнес
Возврат от поставщика	Supplier refund	Zwrot od dostawcy	Повернення від постачальника
Закупка товара	Product purchase	Zakup towaru	Закупівля товару
Аренда	Rent	Czynsz	Оренда
Зарплата сотрудникам	Staff salaries	Wynagrodzenia pracowników	Зарплата працівникам
Доставка и логистика	Delivery and logistics	Dostawa i logistyka	Доставка й логістика
Реклама	Advertising	Reklama	Реклама
Налоги и сборы	Taxes and fees	Podatki i opłaty	Податки й збори
Коммунальные	Utilities	Media	Комунальні
Оборудование	Equipment	Sprzęt	Обладнання
Упаковка	Packaging	Opakowania	Пакування
Банк и комиссии	Bank and fees	Bank i prowizje	Банк і комісії
Вывод себе	Owner withdrawal	Wypłata dla siebie	Виведення собі
Синяя	Blue	Niebieski	Синя
Зелёная	Green	Zielony	Зелена
Чёрная	Black	Czarny	Чорна
Красная	Red	Czerwony	Червона
Фиолетовая	Purple	Fioletowy	Фіолетова
Польский злотый	Polish złoty	Złoty polski	Польський злотий
Российский рубль	Russian ruble	Rubel rosyjski	Російський рубль
Доллар США	US dollar	Dolar amerykański	Долар США
Евро	Euro	Euro	Євро
Украинская гривна	Ukrainian hryvnia	Hrywna ukraińska	Українська гривня
Казахстанский тенге	Kazakhstani tenge	Tenge kazachskie	Казахстанський теньге
Белорусский рубль	Belarusian ruble	Rubel białoruski	Білоруський рубль
Фунт стерлингов	British pound	Funt szterling	Фунт стерлінгів
Чешская крона	Czech koruna	Korona czeska	Чеська крона
Грузинский лари	Georgian lari	Lari gruzińskie	Грузинський ларі
"""#
}

/// Перевод строки на выбранный язык. Ключ — русский текст.
func tr(_ ru: String) -> String { L10n.text(ru) }

/// Перевод с подстановкой: tr("На складе только %@ %@", "5", "кг").
func tr(_ ru: String, _ args: String...) -> String {
    var result = L10n.text(ru)
    for a in args {
        if let r = result.range(of: "%@") { result.replaceSubrange(r, with: a) }
    }
    return result.replacingOccurrences(of: "%%", with: "%")
}
