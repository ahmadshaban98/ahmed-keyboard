# Ahmed Keyboard بۆ ئایفۆنێ

کیبۆردەکێ کوردییە ب وەرگێرانێ ڤە. پێنج جۆرێن کیبۆردێ کوردی تێدا هەنە، و 45 زمان د لیستا وەرگێرانێ دا.

ئەڤ کۆدە هێشتا ل سەر Mac نەهاتیە جەڕباندن. جارا ئێکێ کو تو ڤەدکەی، دبیت Xcode هندەک خەلەتیان نیشا بدەت. وان بۆ Claude فرێکە.

## ئەندرۆید
فۆلدەرێ `Android` کیبۆردێ ئەندرۆیدێیە، ب هەمان پیت و زمانان. GitHub وی چێدکەت و ل سەر مۆبایلەکا تاقیکرنێ دجەڕبینیت، و دادنێتە د branch یا `android` دا. ئەو فایل بێ ئیمزایە؛ ئیمزا ب کلیلا Ahmed دهێتە کرن، کو چ جاران ناچیتە ناڤ ڤێ Repository یێ.

پیت، زمان و رێزمان بۆ ئایفۆنێ و ئەندرۆیدێ ژ ئێک جهی دهێن: `Tools/generate.js`.

## چ د ناڤ دا هەیە
- `AhmedKeyboard.xcodeproj` : ئەڤی د Xcode دا ڤەکە
- `App` : ئاپ ب خۆ، ئەو شاشا کو خەلک دبینیت
- `Keyboard` : کیبۆرد
- `Server` : سێرڤەرێ وەرگێرانێ
- `.github` : ئاپی ل سەر Mac یێن GitHub چێدکەت

## بێ Mac، ب Windows
کۆد ل سەر Mac یێن GitHub دهێتە چێکرن، پاشی ئاپ ژ Windows دهێتە دانان د ئایفۆنێ دا.

1. ل github.com حسابەکێ ڤەکە و Repository یەکا نوی چێکە.
2. هەمی فایلێن ڤێ فۆلدەرێ، ب فۆلدەرا `.github` ژی ڤە، تێدا دانە.
3. ل سەر GitHub پێ ل Actions بدە، پاشی Build iPhone app. دەمێ تەمام بوو، فایلێ Ahmed-Keyboard ژ بنێ لاپەڕی دابگرە و zip ڤەکە. د ناڤ دا `Ahmed-Keyboard.ipa` هەیە.
4. ل سەر Windows ڤان دانە: iTunes و iCloud ژ سایتێ Apple ب خۆ، نە ژ Microsoft Store، و Sideloadly ژ sideloadly.io.
5. ئایفۆنێ ب کابلی گرێدە و Trust هەلبژێرە.
6. فایلێ ipa بکێشە د ناڤ Sideloadly دا، Apple ID بنڤیسە و پێ ل Start بدە. Sideloadly نە یا Apple یە، ژ بەر هندێ باشترە Apple ID یەکا جودا کار بینی، نە یا خۆ یا سەرەکی. PlugIns یان extensions ژێ نەبە، چونکی کیبۆرد ئەوە.
7. ل سەر ئایفۆنێ: Settings › General › VPN & Device Management و باوەریێ بدە حسابێ. ئەگەر داخواز کر، Settings › Privacy & Security › Developer Mode ژی ڤەکە.
8. Settings › General › Keyboard › Keyboards › Add New Keyboard › Ahmed Keyboard.

ب حسابا بێ پارە، هەر 7 رۆژان دڤێت جارەکا دی ب Sideloadly بهێتە دانان.

## 1. ئەگەر Mac هەبیت: ل سەر ئایفۆنا خۆ بجەڕبینە (بێ پارە)
پێدڤی: کۆمپیوتەرەکێ Mac، Xcode 16 یان نویتر، Apple ID یا تە، و کابلێ ئایفۆنێ.

1. `AhmedKeyboard.xcodeproj` ڤەکە.
2. ل لایێ چەپێ پێ ل AhmedKeyboard بدە، پاشی Build Settings، و `APP_BUNDLE_ID` بگوهۆڕە. ناڤەکێ تایبەت بنڤیسە، وەکی `com.navete.ahmedkeyboard`.
3. د Signing & Capabilities دا، بۆ هەردوو تارگێتان (AhmedKeyboard و Keyboard) Team یا خۆ هەلبژێرە.
4. ئایفۆنێ ب کابلی گرێدە، ئایفۆنا خۆ هەلبژێرە و پێ ل ▶ بدە.
5. ئەگەر ئایفۆنێ داخوازا Developer Mode کر: Settings › Privacy & Security › Developer Mode.
6. ل سەر ئایفۆنێ: Settings › General › VPN & Device Management، و باوەریێ بدە حسابا خۆ.
7. Settings › General › Keyboard › Keyboards › Add New Keyboard › Ahmed Keyboard.
8. پێ ل «Ahmed Keyboard» بدە و Allow Full Access ڤەکە. ئەڤە ب تنێ بۆ وەرگێرانێیە.
9. دەمێ دنڤیسی، پێ ل 🌐 بدە هەتا Ahmed Keyboard دهێت.

ب Apple ID یا بێ پارە، ئاپ پشتی 7 رۆژان دراوەستیت و دڤێت جارەکا دی ژ Xcode بهێتە دانان.

## 2. وەرگێران
کلیلا Claude نابیت د ناڤ ئاپی دا بیت، چونکی خەلک دشێن وێ دەربێخن. ژ بەر هندێ سێرڤەرەکێ بچووک هەیە.

1. ل console.anthropic.com کلیلەکا API چێکە و سنۆرەکی بۆ خەرجیێ دانە.
2. ل cloudflare.com حسابەکێ ڤەکە.
3. ل سەر کۆمپیوتەری (Node.js پێدڤییە):
```
cd Server
npm install
npx wrangler login
npx wrangler secret put ANTHROPIC_API_KEY
npm run deploy
```
4. ئەدرێسا کو دەردکەڤیت، ب `/translate` ل دووماهیێ، د `Config/Keyboard-Info.plist` دا ل جهێ `TranslateURL` دانە.

کلیلێ بۆ کەسێ فرێ نەکە و د ناڤ فایلان دا نەنڤیسە.

## 3. بۆ هەمی خەلکی ل App Store
1. Apple Developer Program: 99 دۆلار بۆ سالێ.
2. ناڤێ ئاپی و وێنەیێن شاشێ ل App Store Connect دانە.
3. لاپەڕەکێ پاراستنا نڤیسینان (Privacy Policy) ل سەر ئینتەرنێتێ دانە و لینکێ وی د ناڤ ئاپی دا ژی زێدە بکە. App Store داخواز دکەت.
4. د پرسیارێن App Privacy دا بێژە کو نڤیسین بۆ وەرگێرانێ دچیتە سێرڤەری و Anthropic.
5. د Xcode دا: Product › Archive › Distribute App.
6. بەری هەمیان، ب TestFlight بۆ هەڤالێن خۆ فرێکە دا بجەڕبینن.

## ئالا
ئالا ژ flag-icons هاتینە (MIT License)، ژ بلی ئالا کوردستانێ.
