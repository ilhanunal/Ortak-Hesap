"""Writes lib/l10n/tr.dart and reports English texts without a translation.

Run from the app folder:  python tool/gen_tr.py
"""
import glob
import re
import sys

TR = {
'Groups':'Gruplar','Activity':'Etkinlik','Profile':'Profil','You':'Sen',
'{who} added “{title}”':'{who} “{title}” harcamasını ekledi',
'{who} paid you back':'{who} sana geri ödeme yaptı',
'{who} paid {other} back':'Geri ödeme: {who} → {other}',
'Sync problem: {error}. Retrying...':'Eşitleme sorunu: {error}. Yeniden deneniyor...',
'Could not save: {error}':'Kaydedilemedi: {error}',
'Today':'Bugün','Yesterday':'Dün','All':'Tümü','Expenses':'Harcamalar',
'Settlements':'Ödemeler','Nothing here yet.':'Henüz burada bir şey yok.',
'Skip':'Geç','Get started':'Başla','Next':'İleri',
'Split expenses, not friendships':'Harcamayı böl, dostluğu değil',
'Track shared costs with your flatmates and see exactly who owes whom.':'Ev arkadaşlarınla ortak giderleri takip et, kimin kime ne kadar borcu olduğunu net gör.',
'Everyone sees the same numbers':'Herkes aynı rakamları görür',
'Add an expense in a few seconds. Balances update for the whole group.':'Birkaç saniyede harcama ekle. Bakiyeler tüm grup için güncellenir.',
'Settle up with fewer payments':'Daha az ödemeyle hesaplaş',
'We work out the smallest set of payments that clears every debt.':'Tüm borçları kapatacak en az sayıda ödemeyi biz hesaplarız.',
'Create your account':'Hesabını oluştur','Welcome back':'Tekrar hoş geldin',
'Start splitting expenses with your flatmates.':'Ev arkadaşlarınla harcamaları bölüşmeye başla.',
'Sign in to see your groups and balances.':'Gruplarını ve bakiyelerini görmek için giriş yap.',
'Email':'E-posta','Password':'Şifre','At least 6 characters':'En az 6 karakter',
'Demo: any e-mail and 6+ characters':'Demo: herhangi bir e-posta ve 6+ karakter',
'Show password':'Şifreyi göster','Hide password':'Şifreyi gizle',
'Create account':'Hesap oluştur','Sign in':'Giriş yap','or':'veya',
'Continue with Google':'Google ile devam et',
'Already registered?':'Zaten kayıtlı mısın?','New here?':'Burada yeni misin?',
'Please enter your e-mail and password.':'Lütfen e-posta ve şifreni gir.',
'Something went wrong. Please try again.':'Bir şeyler ters gitti. Lütfen tekrar dene.',
'Google sign-in did not work. Please try again.':'Google ile giriş çalışmadı. Lütfen tekrar dene.',
'Wrong e-mail or password. New here? Create an account.':'E-posta veya şifre yanlış. Yeni misin? Hesap oluştur.',
'This e-mail already has an account. Sign in instead.':'Bu e-postayla zaten bir hesap var. Bunun yerine giriş yap.',
'That e-mail address is not valid.':'Bu e-posta adresi geçerli değil.',
'Use a password with at least 6 characters.':'En az 6 karakterli bir şifre kullan.',
'No internet connection.':'İnternet bağlantısı yok.',
'Google sign-in was cancelled.':'Google ile giriş iptal edildi.',
'Sign-in failed ({code}).':'Giriş başarısız ({code}).',
'Google sign-in failed ({code}).':'Google ile giriş başarısız ({code}).',
'Google did not return a sign-in token.':'Google bir giriş anahtarı döndürmedi.',
'Check your e-mail and password (at least 6 characters).':'E-posta ve şifreni kontrol et (en az 6 karakter).',
'Settle your balance before leaving the group.':'Gruptan çıkmadan önce hesabını kapat.',
'Could not leave the group ({error}).':'Gruptan çıkılamadı ({error}).',
'Mark as paid?':'Ödendi olarak işaretlensin mi?','Cancel':'İptal','Confirm':'Onayla',
'Payment recorded':'Ödeme kaydedildi','Balances':'Bakiyeler','All settled up':'Hesaplar kapandı',
'Nobody owes anything in {name}. New expenses will show up here.':'{name} grubunda kimsenin borcu yok. Yeni harcamalar burada görünecek.',
'Back to group':'Gruba dön','View activity':'Etkinliği gör',
'Suggested payments':'Önerilen ödemeler','Mark as paid':'Ödendi işaretle',
'Member balances':'Üye bakiyeleri',
'You pay {name}':'Sen {name} kişisine ödersin','{name} pays you':'{name} sana öder',
'{from} pays {to}':'{from}, {to} kişisine öder',
'{name} · you are owed':'{name} · alacaklısın','{name} · you owe':'{name} · borçlusun',
'{name} · you are settled up':'{name} · hesabın kapalı',
'1 payment will settle the group':'1 ödeme grubu kapatır',
'{n} payments will settle the group':'{n} ödeme grubu kapatır',
"Your payment of {amount} will be recorded and everyone's balances in {group} will update.":'Senin {amount} tutarındaki ödemen kaydedilecek ve {group} grubundaki herkesin bakiyesi güncellenecek.',
"{name}'s payment of {amount} will be recorded and everyone's balances in {group} will update.":'{name} kişisinin {amount} tutarındaki ödemesi kaydedilecek ve {group} grubundaki herkesin bakiyesi güncellenecek.',
'Expense added':'Harcama eklendi','Discard this expense?':'Bu harcamadan vazgeçilsin mi?',
'What you typed will be lost.':'Yazdıkların kaybolacak.','Keep editing':'Düzenlemeye devam et',
'Discard':'Vazgeç','Close':'Kapat','Add expense':'Harcama ekle','Save':'Kaydet',
'Amount':'Tutar','Description':'Açıklama','Paid by':'Ödeyen','Split':'Bölüşüm',
'Equally':'Eşit','Custom':'Özel','Edit custom amounts':'Özel tutarları düzenle',
'Save expense':'Harcamayı kaydet','Included':'Dahil','Not included':'Dahil değil',
'Custom split':'Özel bölüşüm',
'All {total} assigned':'{total} tutarının tamamı dağıtıldı',
'{amount} left to assign ({assigned} of {total})':'{amount} dağıtılmadı ({total} içinden {assigned} dağıtıldı)',
'{amount} over the total':'Toplamdan {amount} fazla','Apply':'Uygula',
'Enter an amount greater than zero':'Sıfırdan büyük bir tutar gir',
'Add a short description':'Kısa bir açıklama ekle',
'Choose at least one person':'En az bir kişi seç',
'{amount} left to assign':'{amount} dağıtılmadı',
'Home':'Ev','Trip':'Gezi','Other':'Diğer','Create group':'Grup oluştur',
'Group name':'Grup adı','Type':'Tür','Members':'Üyeler','(you)':'(sen)','Admin':'Yönetici',
'Invite friends':'Arkadaşlarını davet et',
'QR code for invite {code}':'{code} davetinin QR kodu',
'Share this link or code to add flatmates.':'Ev arkadaşlarını eklemek için bu bağlantıyı veya kodu paylaş.',
'Code: {code}':'Kod: {code}','Invite link copied':'Davet bağlantısı kopyalandı',
'Copy invite link':'Davet bağlantısını kopyala',
'My Groups':'Gruplarım','Join':'Katıl','Overall balance':'Genel bakiye',
'Your groups':'Grupların','No groups yet':'Henüz grup yok',
'Create a group for your flat or trip, or join one with a code.':'Evin veya gezin için bir grup oluştur ya da kodla bir gruba katıl.',
'Create a group':'Grup oluştur','Join with a code':'Kodla katıl',
'Load demo data':'Demo verilerini yükle','New group':'Yeni grup',
"you're owed":'alacaklısın','you owe':'borçlusun','settled up':'hesap kapalı',
'{n} members':'{n} üye','Insights':'Analiz','Your balance':'Bakiyen',
'No expenses yet. Tap "Add expense" to log the first one.':'Henüz harcama yok. İlkini eklemek için "Harcama ekle"ye dokun.',
'Invite code: {code}':'Davet kodu: {code}','Leave group':'Gruptan çık',
'Leave {name}?':'{name} grubundan çıkılsın mı?','You cannot leave yet':'Henüz çıkamazsın',
'You still owe {amount}. Settle up on the Balances screen first.':'Hâlâ {amount} borcun var. Önce Bakiyeler ekranından hesaplaş.',
'You are still owed {amount}. Settle up on the Balances screen first.':'Hâlâ {amount} alacağın var. Önce Bakiyeler ekranından hesaplaş.',
'The group disappears from your list.':'Grup listenden kalkar.',
'The group disappears from your list. You can join again with the invite code {code}.':'Grup listenden kalkar. {code} davet koduyla tekrar katılabilirsin.',
'OK':'Tamam','Leave':'Çık','You left {name}':'{name} grubundan çıktın',
'you lent {amount}':'{amount} ödünç verdin','you owe {amount}':'{amount} borcun var',
'not involved':'dahil değilsin',
'Join group':'Gruba katıl','Enter invite code':'Davet kodunu gir',
'Ask a flatmate for the 4-character code on their invite screen.':'Davet ekranındaki 4 karakterlik kodu bir ev arkadaşından iste.',
'Group found':'Grup bulundu','Open group':'Grubu aç',
'Give your group a name':'Grubuna bir ad ver',
'You are all settled up':'Tüm hesapların kapalı','1 group':'1 grup','{n} groups':'{n} grup',
'You are owed across {groups}':'{groups} genelinde alacaklısın',
'You owe across {groups}':'{groups} genelinde borçlusun',
'You are owed':'Alacaklısın','You owe':'Borçlusun','You are settled up':'Hesabın kapalı',
'Paid by you':'Sen ödedin','Paid by {name}':'{name} ödedi',
'No group found with this code. Check it and try again.':'Bu kodla grup bulunamadı. Kontrol edip tekrar dene.',
'Could not check the code. Are you online?':'Kod kontrol edilemedi. İnternete bağlı mısın?',
'Could not join. Check your connection and try again.':'Katılınamadı. Bağlantını kontrol edip tekrar dene.',
'{name} insights':'{name} analizi','Last 7 days':'Son 7 gün',
'Who paid this month':'Bu ay kim ödedi','In other currencies':'Diğer para birimlerinde',
'Monthly budget':'Aylık bütçe','Budget for the group':'Grup bütçesi',
'Leave empty to remove the budget':'Bütçeyi kaldırmak için boş bırak',
'Spent this month':'Bu ay harcanan','Your share: {amount}':'Payın: {amount}',
'At this pace: about {amount} by month end':'Bu hızla ay sonuna kadar yaklaşık {amount}',
'Budget used':'Kullanılan bütçe',
'Forecast is {over} over the {budget} budget':'Tahmin, {budget} bütçeyi {over} aşıyor',
'On track for the {budget} budget':'{budget} bütçesi içinde gidiyor',
'Set a budget':'Bütçe belirle','Change budget':'Bütçeyi değiştir',
'No spending in the last 7 days.':'Son 7 günde harcama yok.',
'Spending chart: {summary}':'Harcama grafiği: {summary}',
'No exchange rates yet.':'Henüz döviz kuru yok.','Try again':'Tekrar dene',
'Offline: saved rates of {date}':'Çevrimdışı: {date} tarihli kayıtlı kurlar',
'Rates of {date} (frankfurter.dev)':'{date} tarihli kurlar (frankfurter.dev)',
'Refresh rates':'Kurları yenile',
'Reset demo data?':'Demo verileri sıfırlansın mı?',
'The demo groups are created again with their original numbers. Changes you made inside them are lost.':'Demo grupları ilk rakamlarıyla yeniden oluşturulur. İçlerinde yaptığın değişiklikler kaybolur.',
'Reset':'Sıfırla','Demo data restored':'Demo verileri geri yüklendi',
'Exchange rates are unavailable. Check your connection.':'Döviz kurlarına ulaşılamıyor. Bağlantını kontrol et.',
'Notifications are blocked. Allow them for Ortak Hesap in the phone or browser settings.':'Bildirimler engellenmiş. Telefon veya tarayıcı ayarlarından Ortak Hesap için izin ver.',
'Off':'Kapalı','Every day':'Her gün','Every week':'Her hafta',
'Currency':'Para birimi','Language':'Dil','Theme':'Tema',
'System default':'Sistem varsayılanı','Light':'Açık','Dark':'Koyu',
'Notifications':'Bildirimler',
'New expenses, payments and members in your groups':'Gruplarındaki yeni harcamalar, ödemeler ve üyeler',
'Send a test notification':'Deneme bildirimi gönder',
'Automatic reminders':'Otomatik hatırlatmalar',
'Debt reminder':'Borç hatırlatması','Credit reminder':'Alacak hatırlatması',
'When you owe money in a group':'Bir grupta borcun olduğunda',
'When friends owe you money':'Arkadaşlarının sana borcu olduğunda',
'Turn on notifications to use reminders.':'Hatırlatmaları kullanmak için bildirimleri aç.',
'Reminders also appear when the app is closed.':'Hatırlatmalar uygulama kapalıyken de görünür.',
'In the browser, reminders appear while the app is open.':'Tarayıcıda hatırlatmalar uygulama açıkken görünür.',
'Reset demo data':'Demo verilerini sıfırla','Sign out':'Çıkış yap',
'Notifications are working.':'Bildirimler çalışıyor.',
'{who} joined the group':'{who} gruba katıldı','{who} left the group':'{who} gruptan ayrıldı',
'{who} added “{title}” · {amount}':'{who} “{title}” harcamasını ekledi · {amount}',
'{who} paid you {amount}':'{who} sana {amount} ödedi',
'{who} recorded your payment of {amount} to {other}':'{who}, {other} kişisine yaptığın {amount} ödemeyi kaydetti',
'You have open debts in your groups. Open Ortak Hesap to see who to pay.':"Gruplarında açık borçların var. Kime ödeyeceğini görmek için Ortak Hesap'ı aç.",
'Friends still owe you money. Open Ortak Hesap to check the balances.':"Arkadaşlarının sana hâlâ borcu var. Bakiyeleri görmek için Ortak Hesap'ı aç.",
'Owed {amount}':'{amount} alacak','Owe {amount}':'{amount} borç','Settled':'Hesap kapalı',
}

PAT = re.compile(r"""(?:\.t|\.tr|Msg|AuthException|GroupException)\(\s*(['"])((?:\\.|(?!\1).)*)\1""", re.S)
EXTRA = [  # texts used through variables (onboarding slides, constants)
 'Split expenses, not friendships',
 'Track shared costs with your flatmates and see exactly who owes whom.',
 'Everyone sees the same numbers',
 'Add an expense in a few seconds. Balances update for the whole group.',
 'Settle up with fewer payments',
 'We work out the smallest set of payments that clears every debt.',
 'Settle your balance before leaving the group.',
]

def unescape(lit):
    return lit.replace("\\'", "'").replace('\\"', '"')

used = set(EXTRA)
for f in glob.glob('lib/**/*.dart', recursive=True):
    if f.replace('\\', '/').endswith('l10n/tr.dart'):
        continue
    text = open(f, encoding='utf-8').read()
    for m in PAT.finditer(text):
        used.add(unescape(m.group(2)))

missing = sorted(k for k in used if k not in TR)
unused = sorted(k for k in TR if k not in used)
if missing:
    print('MISSING translations:')
    for k in missing:
        print('  ', repr(k))
if unused:
    print('unused (kept):', len(unused))

def lit(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$') + '"'

lines = [
    '// GENERATED by tool/gen_tr.py - edit the dictionary there, then run it again.',
    '',
    '/// Turkish texts, keyed by the English text used in the code.',
    'const Map<String, String> turkish = {',
]
for k, v in TR.items():
    lines.append(f'  {lit(k)}: {lit(v)},')
lines.append('};')
open('lib/l10n/tr.dart', 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
sys.exit(1 if missing else 0)
