# Moliya iOS app

"Pul hisobi" Telegram botining alohida iPhone ilovasi (Xcode loyihasi). Kirim-chiqim, hisoblar va kartalar, valyutalar, qarzlar, oylik foyda/zarar.

Bot (`sh6shiy/pul-hisobi`) bundan mustaqil ishlaydi. Bu repozitoriya botga tegmaydi.

## iPhone'ga o'rnatish (bepul Apple ID bilan, kabel orqali)
1. Mac'da: `git clone https://github.com/sh6shiy/Moliya-iOS-app.git` va `Moliya.xcodeproj` ni Xcode'da oching.
2. Chapdagi **Moliya** loyihasi → **Signing & Capabilities** → **Team**: Apple ID'ingizni tanlang (yo'q bo'lsa "Add Account…").
   Agar "bundle identifier" xatosi chiqsa, `uz.sh6shiy.moliya` oxiriga biror harf qo'shing.
3. iPhone'ni kabel bilan ulang, tepadagi qurilmalar ro'yxatidan iPhone'ni tanlang, ▶ (Run) ni bosing.
4. Birinchi marta iPhone'da:
   - Sozlamalar → Maxfiylik va xavfsizlik → **Developer Mode** → yoqing (telefon qayta yonadi).
   - Sozlamalar → Umumiy → **VPN va qurilmani boshqarish** → Apple ID'ingiz → **Ishonish**.

Bepul Apple ID bilan ilova **7 kunda** o'chib qoladi (ochilmaydi). Shunda 3-qadamni takrorlang: ma'lumotlar o'chmaydi.

## Botdan ma'lumotlarni ko'chirish
Botda: Sozlamalar → Zaxira nusxa → Nusxa olish. Ilovada: Sozlamalar → Zaxiradan tiklash → joylashtiring.

## Tuzilishi
- `Moliya/index.html` — butun ilova (bot sahifasining nusxasi, Telegram'ga bog'liq qismlarsiz)
- `Moliya/WebView.swift`, `Moliya/MoliyaApp.swift` — iPhone ilovasi qobig'i
- Ma'lumotlar faqat iPhone'da saqlanadi. Vaqti-vaqti bilan "Zaxira nusxa" olib qo'ying.
