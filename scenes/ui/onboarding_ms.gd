extends RefCounted

## Malay text for the onboarding pages (onboarding.gd). DRAFT: have it checked with the English.

## One body per page, in the same order as PAGES in onboarding.gd.
const BODIES := [
	"""[b]Secara ringkas[/b]
• Anda bermain permainan cerita, dan kami mengkaji apa yang pilihan anda tunjukkan tentang personaliti.
• Penyertaan adalah pilihan anda. Anda boleh berhenti pada bila-bila masa.
• Kami tidak meminta nama anda, dan data anda digunakan untuk kajian ini sahaja.

[b]Tentang kajian ini[/b]
TraitDeck ialah permainan cerita berlatarkan Minggu Ta'aruf UIAM. Ia sebahagian daripada Projek Tahun Akhir yang mengkaji sama ada permainan boleh menggambarkan personaliti sebaik soal selidik biasa.

[b]Apa yang anda akan lakukan[/b]
Anda akan bermain tiga bab pendek yang mengambil masa kira-kira {duration} minit. Tiada jawapan yang salah, dan anda tidak boleh gagal. Permainan ini dalam bahasa Inggeris.

[b]Apa yang kami kumpulkan[/b]
• [b]Pilihan anda[/b]: kad yang anda pilih dan jawapan anda kepada beberapa soalan pendek
• [b]Cara anda bermain[/b]: cara anda bergerak, apa yang anda berinteraksi dengannya dan kepantasan anda bertindak balas
• [b]Tentang anda[/b]: umur anda, serta jantina, kulliyyah, tahun pengajian dan kewarganegaraan jika anda mahu berkongsi
• [b]Maklumat perhubungan[/b]: hanya jika anda bersetuju dengan susulan

Kami tidak menerangkan cara setiap tindakan dinilai sebelum anda bermain, kerana ia boleh mengubah cara anda bermain. Anda boleh bertanya kepada kami selepas itu.

[b]Cara kami menggunakan dan melindunginya[/b]
• Kami menggunakan data anda untuk kajian ini sahaja. Kami tidak menjualnya atau berkongsi dengan sesiapa di luar pasukan penyelidik.
• Data disimpan dalam komputer ini di bawah kod peserta rawak. Permainan ini tidak menghantar apa-apa melalui internet.
• Maklumat perhubungan disimpan dalam jadual yang berasingan daripada jawapan anda.
• Kami menyimpan data anda sehingga {keep_until_ms}, kemudian memadamkannya.

[b]Hak anda[/b]
Anda boleh meminta untuk melihat, membetulkan atau memadamkan data anda, atau menarik balik persetujuan anda, tanpa memberi sebab. Hubungi {researcher} dan berikan kod peserta anda, yang akan dipaparkan sebelum permainan bermula. Jika anda berhenti awal, data yang telah direkodkan kekal disimpan sehingga anda meminta kami memadamkannya.

Kami mengikut prinsip Akta Perlindungan Data Peribadi 2010 (PDPA) Malaysia.

[b]Sila ambil perhatian[/b]
Permainan ini ialah alat penyelidikan, bukan ujian perubatan atau psikologi. Keputusannya bukan satu diagnosis.""",
	"""Sila tandakan setiap pernyataan yang anda setuju. Ketiga-tiganya diperlukan untuk mengambil bahagian.

Jika anda tidak bersetuju, permainan akan ditutup dan tiada apa-apa akan disimpan. Anda juga boleh mengubah fikiran kemudian dan meminta kami memadamkan data anda.

Persetujuan untuk dihubungi bagi susulan ialah pilihan berasingan, yang akan ditanya kemudian.""",
	"Kami menggunakan maklumat ini hanya untuk menggambarkan kumpulan peserta kajian. Ia disimpan bersama kod peserta anda.\n\nHanya umur wajib diisi. Yang lain boleh dijawab \"Tidak mahu menyatakan\".",
	"Selepas permainan, kami ingin menjemput anda ke penilaian susulan yang pendek untuk kajian ini. Ia tidak wajib, dan anda boleh bermain tanpanya.\n\nJika anda bersetuju, kami akan menggunakan maklumat anda untuk jemputan itu sahaja.",
	"""[b]Kod peserta anda ialah {code}[/b]
Sila catat atau ambil gambar kod ini. Anda memerlukannya jika mahu melihat, membetulkan atau memadamkan data anda.

[b]Jadilah diri sendiri[/b]
Ini bukan ujian, dan tiada cara bermain yang betul. Pilih apa yang anda benar-benar akan lakukan, walaupun pilihan lain nampak "lebih baik". Jangan tergesa-gesa, dan terokalah sebanyak mana yang anda suka.

[b]Cara bermain[/b]
• [b]WASD[/b] atau [b]kekunci anak panah[/b]: berjalan
• [b]Enter[/b] atau [b]Space[/b]: bercakap atau melihat benda berdekatan, apabila arahan muncul
• [b]Kad[/b]: pilih kad dengan [b]WASD[/b] atau [b]kekunci anak panah[/b], tekan [b]Enter[/b] untuk meletakkannya di tengah dan [b]Enter[/b] sekali lagi untuk sahkan. [b]Backspace[/b] untuk memulangkannya. Anda juga boleh seret dan klik dengan tetikus
• [b]I[/b]: lihat barang yang anda bawa
• [b]Alat kawalan[/b]: batang kiri atau D-pad untuk bergerak dan memilih, [b]Cross[/b] (A) untuk sahkan, [b]Circle[/b] (B) untuk kembali, [b]Triangle[/b] (Y) untuk barang anda, [b]Options[/b] (Menu) untuk jeda
• [b]Esc[/b]: jeda
• Matlamat semasa anda ada di penjuru kiri atas""",
]

## Everything else on the pages, keyed by the English text.
const TEXT := {
	"Bahasa Melayu": "English",  # the language button names the other language
	"Step %d of %d": "Langkah %d daripada %d",
	"About This Study": "Tentang Kajian Ini",
	"Consent": "Persetujuan",
	"About You": "Tentang Anda",
	"Contact Details": "Maklumat Perhubungan",
	"Before You Begin": "Sebelum Anda Bermula",
	"Main Menu": "Menu Utama",
	"Back": "Kembali",
	"Next": "Seterusnya",
	"Begin": "Mula",
	"I Agree": "Saya Setuju",
	"I Do Not Agree": "Saya Tidak Setuju",
	"I have read about this study and I agree to take part.": "Saya telah membaca tentang kajian ini dan setuju menyertainya.",
	"I agree to my answers and how I play being recorded for this study.": "Saya setuju jawapan dan cara saya bermain direkodkan untuk kajian ini.",
	"I am 18 years old or above.": "Saya berumur 18 tahun ke atas.",
	"Yes, you may contact me about the follow-up (optional).": "Ya, saya boleh dihubungi untuk susulan (tidak wajib).",
	"Age": "Umur",
	"Gender": "Jantina",
	"Year of study": "Tahun pengajian",
	"Nationality": "Kewarganegaraan",
	"Email address": "Alamat e-mel",
	"Phone number": "Nombor telefon",
	"e.g. 19": "cth. 19",
	"name@example.com": "nama@example.com",
	"e.g. 012-345 6789": "cth. 012-345 6789",
	"Select...": "Pilih...",
	"Prefer not to say": "Tidak mahu menyatakan",
	"Male": "Lelaki",
	"Female": "Perempuan",
	"Other": "Lain-lain",
	"Foundation": "Asasi",
	"Year 1": "Tahun 1",
	"Year 2": "Tahun 2",
	"Year 3": "Tahun 3",
	"Year 4": "Tahun 4",
	"Year 5 or above": "Tahun 5 ke atas",
	"Postgraduate": "Pascasiswazah",
	"Malaysian": "Warganegara Malaysia",
	"Non-Malaysian": "Bukan warganegara Malaysia",
	"Please tick all three boxes to take part.": "Sila tandakan ketiga-tiga kotak untuk mengambil bahagian.",
	"Please enter your age as a number.": "Sila masukkan umur anda dalam nombor.",
	"You need to be 18 or above to take part.": "Anda perlu berumur 18 tahun ke atas untuk mengambil bahagian.",
	"Please choose an option for each question. You can pick \"Prefer not to say\".": "Sila pilih jawapan bagi setiap soalan. Anda boleh memilih \"Tidak mahu menyatakan\".",
	"Please give an email address or a phone number, or untick the box to skip this.": "Sila berikan alamat e-mel atau nombor telefon, atau nyahtanda kotak untuk langkau.",
	"That email address doesn't look right.": "Alamat e-mel itu nampaknya tidak betul.",
	"That phone number doesn't look right.": "Nombor telefon itu nampaknya tidak betul.",
}
