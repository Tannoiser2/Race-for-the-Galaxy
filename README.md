# Race for the Galaxy

Versione digitale in italiano del gioco di carte di Tom Lehmann (Rio Grande Games), fatta in Godot 4.7.

**Si gioca qui:** https://tannoiser2.github.io/Race-for-the-Galaxy/

## Cosa c'è

- Gioco base, The Gathering Storm, Rebel vs Imperium, The Brink of War, Alien Artifacts, Xeno Invasion e i mondi iniziali promo.
- Obiettivi, conquiste, Prestigio, gioco dell'Invasione, variante per due giocatori esperti, draft (intero o breve).
- 280 carte, carte azione e dorsi tradotti in italiano sulla grafica originale.
- Solitario contro il robot di The Gathering Storm, con i 16 mondi iniziali fino a The Brink of War e tre difficoltà.
- Contro la IA (tre livelli), online con un codice di 4 lettere, oppure sulla TV: lo schermo fa da tavolo e ognuno gioca dal telefono con il QR code.
- La partita si salva da sola nel browser e su Firebase: con il codice di 6 lettere (nel Menu) si riprende da un altro dispositivo.
- Diario, regole illustrate e replay finale continuo.

## Cosa manca o è semplificato

- Alien Artifacts si gioca con le sole carte: il materiale di partenza non contiene la Sfera.
- Le conquiste permettono un solo tentativo per giocatore in ogni fase.

## Com'è fatto

| Cartella | Contenuto |
| --- | --- |
| `scripts/motore.gd` | tutte le regole |
| `scripts/robot.gd` | il robot del solitario |
| `scripts/ia.gd` | giocatori artificiali |
| `scripts/vista.gd` | quello che vedono tavolo, ospiti e telefoni |
| `scripts/tavolo.gd`, `main.gd`, `ui.gd`, `replay.gd` | interfaccia |
| `web/` | pagina del gioco, telefono, collegamento a Firebase (`racegalaxy/`) |
| `tools/carte/` | dati delle carte e traduzione sulle immagini |
| `tests/` | partite simulate, sfide fra IA (`duello.gd`), fotografie dell'interfaccia |

Costruire: `tools/costruisci_web.sh godot` (risultato in `build/web`). Con `?rete=locale` nell'indirizzo la stanza vive fra le schede dello stesso browser, senza Firebase: serve per le prove.
Controllare i caratteri: `python3 tools/controlla_glifi.py`.

La pubblicazione parte da Actions, "Pubblica", oppure con un commit che contiene `[pubblica]`.

## Crediti

Race for the Galaxy è di Thomas Lehmann, illustrazioni di Martin Hoffmann, Claus Stephan e Mirko Suzuki, edito da Rio Grande Games. Progetto amatoriale, non ufficiale.
I dati delle carte sono stati riscontrati con [rftg](https://github.com/bnordli/rftg) di Keldon Jones e collaboratori (nessun codice copiato).
Font: Saira Condensed, Barlow Condensed e Source Sans 3 (licenza OFL).
