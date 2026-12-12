# Demo script (about 5 minutes)

Two presenters: **A** and **B**. Switch speaker at each section (decide who is A and who is B).
Every number below was calculated for the built-in demo data, so reset it first.

## Before the demo (10 minutes earlier)

- [ ] Phone charged, screen timeout set to 5 minutes, **latest APK installed**.
- [ ] Open the app -> **Profile -> Reset demo data -> Reset** so all numbers match this script.
- [ ] Laptop: the app running in Chrome (`flutter run -d chrome`) as the second screen. Same sign-in.
- [ ] **Backup:** the 2-minute screen recording is saved on the phone and on the laptop.
- [ ] Notifications off (Do Not Disturb), brightness up.
- [ ] Figma prototype and the architecture PDF open in browser tabs.

## 1. The problem (0:00-0:40) - A

- Students who share a flat or a trip constantly lend each other money. Notes and chat messages get lost and nobody knows who owes whom.
- Ortak Hesap logs shared expenses, splits them fairly and shows the smallest set of payments that settles everyone.
- Quick look at the Figma prototype: we designed 14 screens, user flow and architecture first, then built the app (show the prototype for 10 seconds).

## 2. Sign in and groups (0:40-1:30) - B

1. Close the app completely and open it. Onboarding -> tap **Skip**. (If the app opens straight on My Groups because you are still signed in, do **Profile -> Sign out** before the demo.)
2. Sign in with any e-mail and password (the demo accepts 6+ characters).
3. **My Groups:** "Flat 4B shows you are owed 120 lira, Eskişehir Trip shows you owe 50, the overall balance is 70. None of these numbers are typed in, they are calculated from the expenses."
4. Open **Flat 4B**. Point at the list: "you lent / you owe" for each expense, and the balance card **+120,00**.

## 3. Add expenses (1:30-3:00) - A

1. Tap **Add expense**. Amount **240**, description **Dinner**, paid by **You**, split **Equally** -> **Save expense**.
   - Say: "240 divided by 4 is 60 each. Our balance is now **+300,00**."
2. Add another one: amount **90**, description **Cinema**, tap **Custom**.
   - Type: You **30**, Ayşe **30**, Mert **20**, Can **5**.
   - The banner says **5,00 left to assign** and **Apply** is disabled. Say: "The app does not allow shares that do not add up."
   - Change Can to **10** -> **Apply** -> **Save expense**.
   - Balance is now **+360,00**.
3. Show the **error handling**: open Add expense and tap **Save expense** with empty fields -> inline errors.

## 4. Balances and settling up (3:00-3:50) - B

1. Tap **Balances**. Say: "Three payments settle the group: Ayşe 170, Mert 120, Can 70. For 4 people the maximum is 3, this is the smallest set."
2. Tap **Mark as paid** next to **Mert** -> **Confirm**. Mert's balance becomes 0 and two payments remain.
3. Optional (30 seconds): mark the other two as paid to show **All settled up**. Then go back.
4. Open the **Activity** tab and show the new entries.

## 5. Offline and local data (3:50-4:20) - A

1. Turn on **airplane mode** on the phone.
2. Close the app completely (remove it from recent apps) and open it again.
3. Say: "No internet, and everything is still here: the session, groups, expenses and payments. They are saved on the device and restored at start."
4. Show **Profile**: switch the theme to **Dark** and back; the choice is saved too.

## 6. How it is built (4:20-5:00) - B

- Show **Figure 1** of the architecture PDF: View -> ViewModel -> Repository -> data. "We use MVVM with Provider. Screens never touch the data directly."
- Run `flutter test` on the laptop (or show the last result): unit tests for money rounding and debt simplification, widget tests for sign-in redirect, adding an expense and balances.
- GitHub: show the commit history with both members' commits.
- Closing: "Next we add Firebase for cloud sync between phones." **[Update this sentence to the real state before the presentation.]**

## If something goes wrong

- The app shows odd data -> **Profile -> Reset demo data**.
- The phone does not work -> use the Chrome version on the laptop, or play the backup video.
- Keep each section on time; skip step 3 of section 4 if you are running late.
