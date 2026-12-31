// Languages and letters. Generated from the tested web version, so both stay the same.
struct Language {
    let code: String      // sent to the server
    let name: String      // name in Badini
    let ownName: String
    let layout: String    // key into `layouts`; empty when there are no letters for it yet
}

// The order matters: flags.png holds the flags in this order, 8 in a row.
let languages: [Language] = [
    Language(code: "bad", name: "بادینی", ownName: "دهۆک", layout: "bad"),
    Language(code: "lat", name: "کوردیا لاتینی", ownName: "Kurdî", layout: "lat"),
    Language(code: "ckb", name: "سۆرانی", ownName: "هەولێر و سلێمانی", layout: "bad"),
    Language(code: "ar", name: "عەرەبی", ownName: "العربية", layout: "ar"),
    Language(code: "en", name: "ئینگلیزی", ownName: "English", layout: "en"),
    Language(code: "tr", name: "تورکی", ownName: "Türkçe", layout: "tr"),
    Language(code: "fa", name: "فارسی", ownName: "فارسی", layout: "fa"),
    Language(code: "de", name: "ئەلمانی", ownName: "Deutsch", layout: "eu"),
    Language(code: "fr", name: "فرەنسی", ownName: "Français", layout: "eu"),
    Language(code: "es", name: "ئیسپانی", ownName: "Español", layout: "eu"),
    Language(code: "it", name: "ئیتالی", ownName: "Italiano", layout: "eu"),
    Language(code: "pt", name: "پورتوگالی", ownName: "Português", layout: "eu"),
    Language(code: "nl", name: "هۆلەندی", ownName: "Nederlands", layout: "eu"),
    Language(code: "sv", name: "سویدی", ownName: "Svenska", layout: "eu"),
    Language(code: "no", name: "نەرویجی", ownName: "Norsk", layout: "eu"),
    Language(code: "da", name: "دانمارکی", ownName: "Dansk", layout: "eu"),
    Language(code: "fi", name: "فینلەندی", ownName: "Suomi", layout: "eu"),
    Language(code: "ru", name: "رووسی", ownName: "Русский", layout: "ru"),
    Language(code: "uk", name: "ئۆکرانی", ownName: "Українська", layout: ""),
    Language(code: "pl", name: "پۆلەندی", ownName: "Polski", layout: ""),
    Language(code: "cs", name: "چیکی", ownName: "Čeština", layout: ""),
    Language(code: "ro", name: "رۆمانی", ownName: "Română", layout: ""),
    Language(code: "hu", name: "مەجەری", ownName: "Magyar", layout: ""),
    Language(code: "el", name: "یۆنانی", ownName: "Ελληνικά", layout: ""),
    Language(code: "bg", name: "بولگاری", ownName: "Български", layout: ""),
    Language(code: "sr", name: "سربی", ownName: "Српски", layout: ""),
    Language(code: "sq", name: "ئەلبانی", ownName: "Shqip", layout: ""),
    Language(code: "hy", name: "ئەرمەنی", ownName: "Հայերեն", layout: ""),
    Language(code: "ka", name: "جۆرجی", ownName: "ქართული", layout: ""),
    Language(code: "az", name: "ئازەری", ownName: "Azərbaycanca", layout: ""),
    Language(code: "he", name: "عیبری", ownName: "עברית", layout: ""),
    Language(code: "ur", name: "ئۆردوو", ownName: "اردو", layout: ""),
    Language(code: "hi", name: "هندی", ownName: "हिन्दी", layout: ""),
    Language(code: "bn", name: "بەنگالی", ownName: "বাংলা", layout: ""),
    Language(code: "zh", name: "چینی", ownName: "中文", layout: ""),
    Language(code: "ja", name: "ژاپۆنی", ownName: "日本語", layout: ""),
    Language(code: "ko", name: "کۆری", ownName: "한국어", layout: ""),
    Language(code: "vi", name: "ڤیێتنامی", ownName: "Tiếng Việt", layout: ""),
    Language(code: "th", name: "تایلەندی", ownName: "ไทย", layout: ""),
    Language(code: "id", name: "ئەندۆنیسی", ownName: "Indonesia", layout: "eu"),
    Language(code: "ms", name: "مالیزی", ownName: "Melayu", layout: "eu"),
    Language(code: "tl", name: "فلیپینی", ownName: "Filipino", layout: "eu"),
    Language(code: "sw", name: "سواحیلی", ownName: "Kiswahili", layout: "eu"),
    Language(code: "uz", name: "ئۆزبەکی", ownName: "Oʻzbekcha", layout: "eu"),
    Language(code: "kk", name: "کازاخی", ownName: "Қазақша", layout: ""),
]

struct Layout {
    let rows: [String]
    let alternates: [String]   // on hold or shift; "-" means none
    let hasCapitals: Bool
}

let layouts: [String: Layout] = [
    "bad": Layout(rows: ["ق و ە ر ت ی ئ ح ۆ پ", "ا س د ف گ ه ژ ک ل", "ز خ ج ڤ ب ن م"],
        alternates: ["آ وو ة ڕ ط ێ ء ع ؤ ث", "أ ش ذ إ غ ھ ي ك ڵ", "ض ص چ ظ ـ » «"],
        hasCapitals: false),
    "sor": Layout(rows: ["ق و ە ر ت ی ئ ح ۆ پ", "ا س د ف گ ه ژ ک ل", "ز خ ج ڤ ب ن م"],
        alternates: ["ء وو ة ڕ ط ێ ي ع - ث", "آ ش ذ ظ غ - - - ڵ", "ض ص چ - - - -"],
        hasCapitals: false),
    "irq": Layout(rows: ["ێ ۆ پ ق ف غ ع ه خ ح ج", "ش س ی ب ل ا ت ن م ک گ", "ئ ژ د ڤ ر ە و ز چ"],
        alternates: ["ض ص ث - - - - ھ - - -", "- - ي - ڵ آ ط - - ك -", "ء أ ذ ؤ ڕ ة وو ظ -"],
        hasCapitals: false),
    "gbd": Layout(rows: ["ق و ە ر ت ی ێ ح ع ۆ پ", "ا س ش د ف گ ه ژ ک ل ئ", "ز خ ج چ ڤ ب ن م"],
        alternates: ["- وو ة ڕ ط ي - - - ؤ ث", "آ ص ض ذ - غ ھ - ك ڵ ء", "ظ - - - - - - -"],
        hasCapitals: false),
    "pc": Layout(rows: ["١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩ ٠", "ق و ە ر ت ی ئ ح ۆ پ", "ا س د ف گ ه ژ ک ل", "ز خ ج ڤ ب ن م"],
        alternates: ["! @ # $ ٪ ^ & * ) (", "` وو ي ڕ ط ێ ء ع ؤ ث", "آ ش ذ إ غ - أ ك ڵ", "ض ص چ ظ ى ة ـ"],
        hasCapitals: false),
    "ar": Layout(rows: ["ض ص ث ق ف غ ع ه خ ح ج", "ش س ي ب ل ا ت ن م ك", "ظ ط ذ د ز ر و ة ى"],
        alternates: ["- - - - ڤ - - - - - چ", "- - ئ پ لا أ إ آ - گ", "- - - - ژ - ؤ ء -"],
        hasCapitals: false),
    "fa": Layout(rows: ["ض ص ث ق ف غ ع ه خ ح ج", "ش س ی ب ل ا ت ن م ک گ", "ظ ط ژ ز ر ذ د پ و چ"],
        alternates: ["- - - - - - - - - - -", "- - ئ - - آ ة - - - -", "- - - - - - - - ؤ -"],
        hasCapitals: false),
    "en": Layout(rows: ["q w e r t y u i o p", "a s d f g h j k l", "z x c v b n m"],
        alternates: [],
        hasCapitals: true),
    "lat": Layout(rows: ["q w e r t y u i o p", "a s d f g h j k l", "z x c v b n m"],
        alternates: ["- - ê - - - û î - -", "- ş - - - - - - -", "- - ç - - - -"],
        hasCapitals: true),
    "tr": Layout(rows: ["q w e r t y u i o p", "a s d f g h j k l", "z x c v b n m"],
        alternates: ["- - - - - - ü ı ö -", "- ş - - ğ - - - -", "- - ç - - - -"],
        hasCapitals: true),
    "eu": Layout(rows: ["q w e r t y u i o p", "a s d f g h j k l", "z x c v b n m"],
        alternates: ["à å é è ß ê ü í ö ó", "ä á ø ñ ò ë ï ú æ", "â ô ç î û ã õ"],
        hasCapitals: true),
    "ru": Layout(rows: ["й ц у к е н г ш щ з х", "ф ы в а п р о л д ж э", "я ч с м и т ь б ю"],
        alternates: ["- - - - ё - - - - - ъ", "- - - - - - - - - - -", "- - - - - - - - -"],
        hasCapitals: true),
    "num": Layout(rows: ["1 2 3 4 5 6 7 8 9 0", "- / : ؛ ( ) & @ \"", ". ، ؟ ! ' + = %"],
        alternates: ["١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩ ٠", "_ \\ ; • [ ] # € “", "… , ? * ’ × ÷ °"],
        hasCapitals: false),
]

/// The Kurdish keyboards behind the keyboard button: key into `layouts`, then name.
let kurdishKeyboards: [(layout: String, name: String)] = [
    ("bad", "بادینی"),
    ("sor", "کوردی سۆرانی"),
    ("irq", "کوردی عیراقی"),
    ("gbd", "کوردی سۆرانی - Gboard"),
    ("pc", "کوردی کۆمپیوتەر"),
]

let emojis: [String] = Array("😀😂😊😍😘😎🤔😢😭😡🙏👍👏💪👋🤝🌹🌸💐💛💚🔥🎉🎁📞📷🎬💼🏠🚗⏰✅").map { String($0) }
