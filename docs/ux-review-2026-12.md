# FinWise — UX/UI pregled (decembar 2026)

## Zaključak

Aplikacija **nije previše složena po funkcijama, ali je složena po strukturi**. Osnovni model je dobar i to treba zadržati: tabela je baza, ima jedan otvoren mesec, mesec se zatvara atomski, a Home služi kao kontrolna soba. Složenost dolazi iz tri izvora:

1. **Navigacija ima previše nivoa i više puteva do iste stranice.**
2. **Vizuelni jezik nije zaključan.** Postoji 23 različite hardkodovane boje, 12 radijusa uglova i 19 veličina fonta.
3. **Aplikacija mnogo „priča“:** oko 208 SnackBar-ova, a pre i posle skoro svakog upisa idu poruke tipa „Saving…“ / „Saved successfully“.

Nijedna od ovih stvari ne traži da se izbaci neka funkcija.

---

## 1. Metod i brojke

Statička analiza koda (`lib/pages`, `lib/widgets`):

| Metrika | Vrednost | Komentar |
|---|---|---|
| Glavni tabovi | 5 (Home, Spending, Budget, Loans/Goals, Invest) | ok |
| Segmenti po tabu | 2 | ok |
| Pod-tabovi unutar segmenta | Projection ima **3** (Calculator / Plan / Performance) | 3. nivo navigacije |
| Gurnute (pushed) pod-stranice | ~13 | ok za ovaj domen |
| Hardkodovane boje | 23 različite | DESIGN_SYSTEM ih definiše ~12 |
| Ljubičasta | `#B084CC` (53×) **i** `#9B59B6` (53×) | dve „iste“ boje |
| Narandžasta / upozorenje | `#FFB84D`, `#FFA500`, `#FF8C42` | tri boje za isto značenje |
| Tamne površine | `#1E2432`, `#2D3748`, `#2A3142`, `#2A2F3D`, `#252B3B`, `#3A3F50` | 6 nijansi „kartice“ |
| Radijusi | 2, 3, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24 | trebaju 3 |
| Veličine fonta | 19 različitih (9–48) | trebalo bi ~6 |
| Tipovi dugmadi | Elevated 42, Filled 18, Text 73, Outlined 11, FAB 11 | primarna akcija nema jedan oblik |
| Dijalozi / bottom sheet | 37 / 5 | unos je uglavnom kroz dijaloge |
| SnackBar | ~208 | previše povratnih poruka |
| Najveće stranice | Loan calculator 2.824, Projection 2.608, Portfolio 2.056 linija | to su i UX „teške“ stranice |

---

## 2. Nalazi (po prioritetu)

### P1 — Isti ekran na dva načina (Home → push stranice)
Pločice na Home-u otvaraju **novu kopiju** stranice preko `Navigator.push` (`LifeExpensesPage`, `PortfolioPage`, `GoalsPage`, `LoansPage`), umesto da prebace na odgovarajući tab. Posledice:
- korisnik završi na istoj stranici, samo bez donje navigacije i sa strelicom „nazad“;
- dve instance mogu da imaju različite neprimenjene izmene (jer postoji `UnsavedChangesBanner`);
- ne zna se „gde sam“.

**Predlog:** pločica treba da prebaci tab i segment (`MainNavigation.goTo(tab, segment)`), a ne da gura stranicu. Push ostaje samo za detalje (goal/loan detail, breakdown, kategorija).

### P1 — Projection ima tri nivoa navigacije
Invest → segment Projection → interni tabovi Calculator / Plan / Performance. Pri tome „Performance“ zvuči kao sheet Performance (koji je nešto drugo).
**Predlog:**
- Calculator je alat sa „šta-ako“ unosom i ne čuva podatke. Premesti ga u akciju u zaglavlju („Kalkulator“) kao gurnutu stranicu, kao što je već urađeno sa Loan calculatorom.
- Plan i Actual spoji u **jedan prikaz**: lista godina u kojoj svaka godina pokazuje plan i ostvareno jedno pored drugog, sa jednim grafikonom poređenja. Tako nestaje ceo nivo tabova.
- Interni tab preimenuj iz „Performance“ u „Ostvareno“, da se ne meša sa sheet-om.

### P1 — Previše povratnih poruka
Šablon „Saving… → Saved successfully!“ (plus „Data refreshed from Excel“ — zastarela reč, sada je to Google Sheets) stvara buku na svakom koraku.
**Predlog:**
- uspeh prikaži **lokalno**: optimistično ažuriranje, kratak spinner na dugmetu ili ✓ ikonica;
- SnackBar ostavi samo za **greške** i za radnje koje se mogu poništiti („Unos obrisan · VRATI“);
- napravi jedan helper `showResult(context, ok:, message:)`, da ne bude 208 ručnih poziva. Usput se rešava i „raw error string“ iz Known Limitations.

### P2 — Boje: zaključati paletu
Dizajn sistem je dobar, ali ga kod ne koristi kroz tokene.
**Predlog:** `lib/theme/fw_colors.dart` sa ~10 semantičkih tokena i `ThemeData` (dark) u `main.dart`:

| Token | Boja | Zamenjuje |
|---|---|---|
| `bg` | `#14161F` | |
| `surface` | `#1E2432` | |
| `surfaceHigh` | `#2A3142` | `#2D3748`, `#2A2F3D`, `#252B3B`, `#3A3F50` |
| `accent` / `positive` | `#4ECDC4` | `#6EEEE4`, `#6BCB77`, `#2ECC71` (kao „pozitivno“) |
| `negative` | `#FF6B6B` | `#E74C3C`, `#FF8B8B` |
| `warning` | `#FFB84D` | `#FFA500`, `#FFD93D` |
| `invest` | `#B084CC` | `#9B59B6` |
| `info` | `#4A9FFF` | |
| `textMuted` | `#9CA3AF` | |
| `textDisabled` | `#6B7280` | |

Bitnije od nijanse: **neka svaka boja ima jedno značenje u celoj aplikaciji.** Na primer, ljubičasta je uvek investicije, plava uvek štednja, crvena uvek rashod ili dug, mint uvek primarna akcija ili „dobro“. Sada mint znači i akciju, i pozitivno, i „portfolio“ na nekim grafikonima.

Pošto `ThemeData` nije taman, svaka stranica sama postavlja boje. Kad se uvede pravi dark `ThemeData` (`colorScheme`, `inputDecorationTheme`, `filledButtonTheme`, `dialogTheme`, `snackBarTheme`), nestaje veliki deo `backgroundColor:` / `style:` koda, a nove stranice su automatski dosledne.

### P2 — Dugmad: jedna hijerarhija
| Uloga | Oblik |
|---|---|
| Primarna akcija na ekranu (Sačuvaj, Zatvori mesec, Dodaj) | `FilledButton`, mint, radijus 12, visina 48 |
| Sekundarna | `OutlinedButton` ili `TextButton` |
| Brzo dodavanje na listi | jedan FAB, **uvek dole desno** (sada je na Spending Log-u centriran) |
| Destruktivno | `TextButton` u crvenoj, samo u dijalogu potvrde |

`ElevatedButton` (42×) na tamnoj temi daje senku i „Material 2“ izgled. Zameni ga sa `FilledButton`.

### P2 — Radijusi i tipografija
- Radijusi: **8** (chip, input, malo dugme), **12** (dugme, kartica), **20** (bottom sheet). Ukloni 2/3/4/6/10/14/16/18/24, osim za progress bar.
- Font: 11 caption · 13 body-small · 15 body · 18 naslov kartice · 24 naslov sekcije · 32 glavni broj (Net Worth). Koristi `TextTheme`, ne `fontSize:` u kodu.

### P2 — Najčešća radnja: unos troška
Dodavanje troška je radnja koja se radi svakodnevno, a nalazi se na tabu Spending iza FAB-a i dijaloga.
**Predlog:**
- globalni „+ Trošak“ na Home-u (FAB ili veliko dugme ispod „Ostalo ovog meseca“);
- unos kao **bottom sheet** (palac dohvata, tastatura ne prekriva) sa redosledom: iznos (autofocus, numerička tastatura) → kategorija kao chipovi poslednjih/najčešćih → opcioni datum i opis;
- posle čuvanja sheet ostaje otvoren sa „+ Još jedan“, a ne prikazuje se SnackBar.

### P3 — Lokalizacija i mešanje jezika
Budget, Portfolio, Projection, Statistics, Loan calculator i Login su još samo na engleskom, pa korisnik na srpskom gleda ekrane na dva jezika. To se doživljava kao „nedovršeno“ i povećava utisak složenosti više nego što deluje. Najviše hardkodovanog teksta imaju `portfolio_page` (16), `compounding_page` (16), `goals_page` (14) i `loans_page` (8).

### P3 — Budget: Plan vs Trends
Trends (Statistics) je analitika i čita se ređe. Ima smisla da bude segment, ali Home već ima „Budget used / Left this month“. Proveri da li je Plan potreban kao posebna stranica ili može da bude **ekran podešavanja** (procenti se menjaju retko). Moj predlog je da Budget ostane kakav jeste: radi i nije zbunjujući.

### P3 — Settings meni
Valuta, jezik, sakrivanje vrednosti, poreski profil, kategorije, prihodi i dev akcije su u jednom meniju. Predlog je da se podeli u dve grupe: **„Moji podaci“** (prihodi, kategorije, poreski profil) i **„Aplikacija“** (valuta, jezik, privatnost, odjava). Dev akcije ostaju samo u debug-u, kao i sada.

---

## 3. Šta NE bih menjao

- **5 tabova + 2 segmenta.** To je dobar kompromis za ovoliki domen. Spajanje bi sakrilo funkcije, a razdvajanje bi napravilo previše tabova.
- **Home kao kontrolna soba sa pločicama.** Koncept je odličan; menja se samo šta tap radi (P1).
- **„Mesečno ažuriranje“ kao jedno veliko dugme.** Jasan ritual, atomsko zatvaranje meseca. Zadržati.
- **Tamna tema i mint akcenat.** Lepo je i čitljivo. Ne treba nova paleta, treba disciplina u postojećoj.
- **Pristup podacima (Sheets kao baza, keš od 5 min, repository).** Za korisnika je ovo nevidljivo i ispravno. Jedino UX unapređenje je **optimistično ažuriranje**: prikaži promenu odmah, a sinhronizuj u pozadini. Tako se ne čeka API i nestaje potreba za „Saving…“ porukama.
- **Porez / IBKR / Contributions.** Složeno, ali je zakopano tamo gde treba (Invest → Contributions → …) i ne opterećuje korisnika koji ga ne koristi.
- **Loan calculator i Projection calculator** kao alati. Zadržati, samo kao gurnute stranice.

---

## 4. Predloženi redosled rada

| # | Izmena | Trud | Efekat |
|---|---|---|---|
| 1 | Home pločice prebacuju tab umesto push | mali | veliki (orijentacija) |
| 2 | Tokeni boja + dark `ThemeData` | srednji | veliki (doslednost, manje koda) |
| 3 | SnackBar samo za greške i undo + `showResult` helper | srednji | veliki (mirnija aplikacija) |
| 4 | Brzi unos troška sa Home-a (bottom sheet) | srednji | veliki (svakodnevna radnja) |
| 5 | Projection: kalkulator kao push, Plan+Ostvareno spojeni | veći | srednji |
| 6 | Dugmad / radijusi / tipografija kroz temu | mali (posle #2) | srednji |
| 7 | Lokalizacija preostalih stranica | srednji | srednji |
| 8 | Settings u dve grupe | mali | mali |

Tačke 1–4 daju oko 80% osećaja „jednostavnije“, a ne uklanjaju nijednu funkciju.

## 5. Kratak test na telefonu (2. dec 2026)

Test je urađen preko adb-a, samo uz čitanje (ništa nije sačuvano). Prekinut je posle drugog zadatka, jer se telefon istovremeno koristio za praćenje sesije.

**Home**
- Hijerarhija je jasna: Net Worth je velik, a grafik je čitljiv. ✓
- Pločica „Budget used“ prikazuje **dva različita iznosa**: €1.036,03 („31% of income“) i „€101,14 of €1.069,10“. Nije jasno šta je „budget“: prvi broj su svi rashodi meseca, a drugi je promenljivi trošak naspram plana. **Predlog:** ostavi jedan broj (€101,14 od €1.069,10 promenljivog) i nazovi pločicu „Potrošeno (promenljivo)“. Ukupni rashod ide u breakdown.
- „Left this month“ je zeleni naslov, a „Savings plan 40%“ stoji ispod progres bara koji meri nešto drugo (69%). Bar treba označiti ili ukloniti.
- Pločice Portfolio i Net Worth Mix su dobre. Mix koristi plavu, ljubičastu i narandžastu, što je u skladu sa predlogom o značenju boja. ✓
- Ceo UI je na engleskom.

**Tap „Budget used“ → Spending**
- Potvrđen P1: otvara se gurnuta stranica **bez donje navigacije**, sa strelicom nazad.
- Naslov je „Life Expenses“, a tab se zove „Spending“. Isti pojam ima dva imena, pa jedno treba izabrati.
- FAB je **crven/koralni sa ljubičastim „+“**, centriran, i **prekriva iznos poslednjeg unosa**. Crvena boja govori „opasno/obriši“, a ne „dodaj“. **Predlog:** mint FAB dole desno i dodatni prostor na dnu liste.
- Svaki red ima **crvenu ikonicu kantice**, pa je brisanje vizuelno najistaknutija radnja na ekranu. **Predlog:** brisanje prevlačenjem (swipe) uz „VRATI“ u SnackBar-u, ili kroz long-press meni.
- Svi iznosi su crveni. Na listi rashoda je to suvišno, jer je sve rashod; neutralna bela boja je mirnija. Crvenu ostavi za prekoračenje.
- „Last Modified 2026-12-01“ zauzima pola kartice, a korisniku malo znači. Na to mesto može „ostalo od plana“.
- „By category“ sa procentima i barovima je odlično. ✓

Zadaci 3–5 (mesečno ažuriranje, kupovina akcija, napredak cilja) nisu prođeni.

## 6. Status primene (grana `uxui`)

Urađeno:
- Pločice na Home-u prebacuju tab i segment (`AppNav.goTo`); push ostaje samo za detalje (Net Worth, breakdown, Trends).
- Tokeni boja i tamna `ThemeData` (`lib/theme/fw_theme.dart`). Duplikati su spojeni: druga ljubičasta, `#FFA500`, `#E74C3C`, `#FFD93D` u kartici rezervnog fonda i četiri nijanse površine. Krediti su sada crveni (dug), a ne ljubičasti kao portfolio.
- Uklonjene su poruke o uspehu i napretku („Saving…“, „…successfully“) na Budget, Goals, Loans, Portfolio, Spending i Projection; greške su ostale. Brisanje troška ima „Vrati“. Poruke sa „Excel“ su ispravljene.
- Brz unos troška: dugme „+ Trošak“ na Home-u i na Spending-u otvara bottom sheet (iznos → kategorija kao chip → opis, „Dodaj još jedan“).
- Projection: kalkulator je dugme u zaglavlju i otvara posebnu stranicu; interni tabovi su Plan | Ostvareno.
- Sva dugma za dodavanje su dole desno, u mint boji.
- Home: „Potrošeno ovog meseca“ prikazuje jedan glavni broj; traka ima natpis („Promenljivo X od Y“). Traka „Ostalo“ ima belu oznaku za plan štednje. Natpisi pločica su lokalizovani.
- Spending: naslov je „Troškovi“, iznosi su beli, brisanje je prevlačenjem, a „Last modified“ je zamenjen sa „od X planirano · ostalo Y“ i trakom.
- Settings meni ima razdelnike između grupa.

Nije urađeno (veći posao, zasebno):
- Spajanje Plana i Ostvarenog u Projection-u u jedan prikaz.
- Lokalizacija stranica Budget, Portfolio, Projection, Statistics i Loan calculator.
- Prelazak svih stranica na `FwColors`/`TextTheme` umesto hardkodovanih vrednosti (radijusi, veličine fonta). Tema to već pokriva za nove i podrazumevane widgete.

## 7. Ograničenje ovog testa

Pregled je urađen nad kodom (struktura, tokovi, merenje doslednosti), bez pokretanja aplikacije na uređaju. Pre implementacije bih preporučio kratak test sa ekranom: 5 zadataka (unesi trošak, proveri koliko je ostalo za mesec, zatvori mesec, dodaj kupovinu akcija, proveri napredak cilja), uz merenje broja tapova i mesta gde se zastaje.
