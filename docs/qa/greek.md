# QA — Greek translation (M9, ADR-0014)

The Greek text (`shared/i18n/app_el.arb`) is a **draft for the owner's review**. Change any string directly in
that file; the tests check keys and placeholders, not wording.

## Choices to review
- **Tone:** informal singular ("εσύ": *Πάτα*, *Γράψε*, *Διάλεξε*) everywhere, like the English "you".
- **Key terms** (one Greek word per concept, so they don't collide):

| English | Greek | Notes |
|---|---|---|
| Reach out (tab) | Να τα πούμε | "Επικοινωνία" was taken by the next two |
| Interaction(s) | Επικοινωνία / Επικοινωνίες | Log interaction = Καταγραφή επικοινωνίας |
| Contact (phone, email, apps) | Στοιχεία επικοινωνίας | |
| Follow-up | Εκκρεμότητα | the sheet title is "Να τα ξαναπούμε" |
| Facts | Πληροφορίες | "Στοιχεία" means contact details |
| Contact goal | Στόχος επικοινωνίας | |
| Circles (default) | Κολλητοί, Φίλοι, Οικογένεια, Σχέση, Φλερτ, Επαγγελματικά, Γνωστοί | |
| Upcoming | Προσεχώς | |
| Name day | Γιορτή | |
| Backup & data | Αντίγραφα & δεδομένα | |
| Take the tour | Ξενάγηση | |
| Confirmation words | ΑΝΤΙΚΑΤΑΣΤΑΣΗ, ΔΙΑΓΡΑΦΗ | typed ignoring case and accents |

- **Gender:** written to avoid it where possible (*Αγαπημένο* = the person, *Του/της αρέσει*, *Εκείνος/η*).
- **Kept in English:** app and service names (Kinlines, WhatsApp, Viber, Email, SMS, Social media), "Tech meetup" in the
  tour's sample data.

## Checklist
- [ ] Owner read-through of every screen in Greek (Settings → Language → Ελληνικά)
- [ ] F-026 colour theme names (working: Μωβ-μπλε, Άμμος, Ουρανός, Φασκόμηλο, Ροζ, Κακάο, Νύχτα) and the Appearance screen
- [ ] Notifications in Greek (birthday, follow-up, daily summary) and the channel name in Android settings
- [ ] Dates in Greek (Upcoming, person page, backup date): month and weekday names, order
- [ ] Search finds Greek names with and without accents (BR-PERSON-03)
- [ ] Replace / Delete all: typing αντικατασταση / διαγραφη works
- [ ] 200% text in Greek on the device (widget tests cover the main pages)
- [ ] Settings → Language → Phone's language follows a Greek / English phone

## Runs
| Date | Build | Device / OS | Result | Notes |
|---|---|---|---|---|
