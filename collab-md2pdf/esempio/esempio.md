---
title: Guida rapida a md2pdf
subtitle: Dal Markdown a un PDF in stile COLLAB, con copertina, box colorati e codice colorato come in VS Code
author: Mario Rossi
date: Ottobre 2026
org: COLLAB — Collaborative Development Group
org_sub: Laboratorio di Ricerca per la Collaborazione in Rete | Dipartimento di Informatica · Università degli Studi di Bari Aldo Moro
kicker: Esempio
numbers: true
---

## Come funziona

Scrivi un normale file **Markdown** e lancia:

```bash
python md2pdf.py documento.md
```

Accanto al file compare `documento.pdf`: copertina, indice delle sezioni, numeri di pagina e la barra navy e ambra in fondo a ogni pagina.

![Il percorso di un documento.](immagini/flusso.svg)

Le immagini con una didascalia diventano figure numerate; i percorsi sono relativi al file `.md`.

### Il frontmatter

Le righe tra i due `---` in cima al file sono facoltative. Senza, il titolo è il primo `# Titolo` del testo.

| Chiave | A cosa serve |
|---|---|
| `title`, `subtitle` | Titolo e sottotitolo della copertina |
| `author`, `date` | Autore e data (senza data: il mese corrente) |
| `org`, `org_sub` | Ente nel blocco navy; in `org_sub` più righe separate da una barra verticale |
| `kicker` | Piccola scritta sopra il titolo |
| `numbers: true` | Numera le sezioni (1, 2, 3 e 1.1, 1.2…) |
| `toc: false`, `cover: false` | Senza indice, o senza copertina |
| `lang: en` | Etichette in inglese (Note, Tip, Listing…) |

## Testo e liste

Il testo va a capo da solo; *corsivo*, **grassetto**, `codice` e [link](https://github.com/collab-uniba) funzionano come al solito.

1. Le liste numerate hanno i numeri in navy.
2. Le liste puntate hanno i pallini azzurri:
   - anche annidate, con due o tre spazi;
   - con `codice` dentro.
3. Un blocco di codice dentro una lista resta nella lista:

   ```bash
   pip install -r requirements.txt
   ```

- [x] Le liste di cose da fare
- [ ] mostrano le caselle

> Una citazione normale ha la barra ambra a sinistra.

Una nota a piè di pagina si scrive così[^1].

[^1]: E finisce in fondo al documento.

## Box

:::note Un box di nota
Per informazioni utili, ma che si possono saltare.
:::

:::tip Suggerimento
Per un trucco che fa risparmiare tempo.
:::

:::warning Attenzione
Per un errore che è facile fare.
:::

:::deepdive Come funziona sotto
Per chi vuole sapere di più: un approfondimento.
:::

Funzionano anche gli avvisi di GitHub, così lo stesso file si legge bene anche lì:

> [!IMPORTANT]
> Questo box viene da `> [!IMPORTANT]`. Ci sono anche `[!NOTE]`, `[!TIP]`, `[!WARNING]` e `[!CAUTION]`.

:::exercise Esercizio 1 — Prova tu
Copia questo file, cambia il titolo e lancia `python md2pdf.py`. Dentro un esercizio puoi mettere testo, liste e codice.
:::

:::mission Missione — Il box più scuro
Un box navy, per un obiettivo o un'introduzione da mettere in evidenza.
:::

## Codice

Senza attributi, il codice si colora come in Visual Studio Code, per molti linguaggi:

```python
def saluta(nome: str) -> str:
    # una funzione di esempio
    return f'Ciao, {nome}!'
```

```javascript
const totale = [1, 2, 3].reduce((a, b) => a + b, 0);
console.log(`totale: ${totale}`);
```

Con un titolo diventa un listato numerato:

```python {title="contatore.py"}
import time

for i in range(3):
    print(i)
    time.sleep(1)
```

I comandi della shell (`bash`, `sh`, `powershell`…) sono riquadri scuri; il nome del terminale è facoltativo:

```bash {terminal="Terminale 2"}
python contatore.py
```

E ciò che stampano va in un riquadro grigio:

```text {output}
0
1
2
```

```text
Un blocco text è testo preformattato neutro:
  alberi di cartelle, formule, tabelle ASCII.
```
