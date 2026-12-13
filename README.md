# Checklist ✅

App per iPhone (SwiftUI, iOS 17+) per segnarsi le cose da fare.

**Cosa fa**
- Apri l'app e trovi subito l'elenco delle cose da fare, come un blocco appunti
- Il tasto **+** in basso aggiunge una nuova cosa
- **Categorie** con il loro colore, create e modificate dall'app (menu ⋯ → *Categorie*);
  all'inizio ci sono *Personale*, *Lavoro* e *Spesa*
- In alto due sezioni: **Tutte** (elenco generale) e **Per categoria**
  (cose da fare divise per categoria, con un + accanto a ogni titolo per aggiungere lì)
- Note e priorità (`!`, `!!`, `!!!`) facoltative
- **Promemoria facoltativo** con data e ora: in quel momento arriva una notifica
  (la prima volta l'app chiede il permesso: tocca **Consenti**)
- Tocca il cerchio per completare; le completate finiscono in fondo, nascoste
- Scorri a destra per completare, a sinistra per eliminare
- Tema **Automatico / Chiaro / Scuro** dal menu ⋯ → *Tema*
- Grafica minimal in bianco e nero: il colore è solo nei pallini delle categorie
- I dati restano solo sul telefono

---

## 1. Compilare l'app (gratis, con GitHub)

Ogni volta che il codice viene caricato sul ramo `main`, GitHub compila l'app su un Mac virtuale
(file `.github/workflows/build.yml`) e pubblica **Checklist.ipa** nella pagina **Releases** del repository.

Puoi anche avviarla a mano: scheda **Actions** → **Compila IPA** → **Run workflow**.
Ci mette circa 5 minuti.

## 2. Installarla sull'iPhone (da Windows)

Serve **Sideloadly** (gratis, sideloadly.io) oppure **AltStore** (altstore.io).

Con Sideloadly:
1. Installa **iTunes** e **iCloud** dal sito Apple (non la versione del Microsoft Store), poi Sideloadly.
2. Collega l'iPhone al PC con il cavo e tocca **"Autorizza"** sul telefono.
3. Scarica `Checklist.ipa` dall'ultima release e trascinalo su Sideloadly.
4. Inserisci il tuo Apple ID e premi **Start**.
5. Sull'iPhone: **Impostazioni → Generali → VPN e gestione dispositivi** → tocca il tuo Apple ID → **Autorizza**.
6. La modalità sviluppatore deve essere attiva (ce l'hai già).

## 3. Ogni settimana

Con un Apple ID gratuito l'app **scade dopo 7 giorni**. Per rinnovarla rifai il punto 2
con lo stesso `.ipa` (in Sideloadly puoi attivare il rinnovo automatico).
**I tuoi promemoria non si perdono** se reinstalli sopra senza prima eliminare l'app.

> ⚠️ Non eliminare l'app dal telefono: cancelleresti anche i promemoria. Reinstallala e basta.

---

## Struttura

```
Checklist/
  ChecklistApp.swift         avvio app
  Models.swift               categorie e cose da fare (SwiftData)
  NotificationManager.swift  notifiche dei promemoria
  Views/
    HomeView.swift           elenco principale, filtro categorie, tasto +
    TaskEditView.swift       nuova cosa da fare / modifica
    CategoriesView.swift     gestione categorie (nome, colore, ordine)
  Assets.xcassets            icona
project.yml                  configurazione progetto (XcodeGen)
```
