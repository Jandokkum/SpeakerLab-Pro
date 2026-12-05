# Boxsim.exe — aangetroffen functieverwijzingen

Bron: statische inspectie van het door de gebruiker aangeleverde `Boxsim.exe` (PE32 Windows GUI, Intel i386). Dit is een inventaris van herkenbare tekst/strings, geen volledige functionele analyse of bewijs dat elke optie in iedere versie actief is.

Herkenbare onderdelen en termen:
- Chassis/driverbestanden, filters/wisselfilters, projecten en onderdelenbibliotheek (`Chassis`, `Filters`, `Projekte`, `Weichenbauteile`).
- Driverparameters en validatie van `fs`, `Rdc`, `Qes`, `Qms`, `Vas`, `Sd`.
- Import van frequentierespons als ASCII met frequentie, amplitude in dB en/of fase.
- Import van impedantierespons als ASCII met frequentie, impedantiemagnitude in ohm en fase in graden.
- Meetdata als tekst met tab of spatie als scheiding; decimale punt of komma; eenheden achter waarden kunnen genegeerd worden.
- Driver-directiviteitscurves (`Directional frequency responses`).
- Behuizingstypen: gesloten en basreflex; enclosure volume, losses/Q-factoren en poort-gerelateerde berekeningen.
- Baffle: afmetingen, driverpositie, chamfers, diffraction/baffle influence.
- Akoestische offset/driverpositie, inclusief positie achter het baffle-vlak.
- Gecombineerde frequentierespons inclusief baffle, crossover en actieve filters.
- Referenties naar maximum-SPL-voorspelling en extensie van laagfrequente respons.

## Gevolg voor de Mac-herimplementatie
Deze onderdelen zijn opgenomen in de functionele eisenlijst. Ze worden niet als reeds geïmplementeerd beschouwd. De eerstvolgende ontwikkelstappen zijn: de meetimport volledig in de UI integreren en visualiseren (inclusief fase), de solver tegen bekende R/C/L-cases testen, en daarna driver-directiviteit, baffle-diffractie en enclosure losses afzonderlijk modelleren en valideren.
\n\n## Implementatiestatus 0.4\nDe akoestische som van driverbranches is toegevoegd en getest op in-fase optelling en polariteitsuitdoving. Dit dekt nog niet de gezamenlijke elektrische belasting van meerdere filterbranches.\n\n\n## Implementatiestatus 0.5\nDe R/C/L-filterbranches en alle driverbelastingen worden nu gezamenlijk opgelost via één knooppuntanalyse. Akoestische sommatie volgt op basis van de resulterende branchspanningen.\n

## SpeakerLab Pro implementation status — prototype 0.8
Implemented in this prototype:
- Multi-driver project data model with backward migration from single-driver projects.
- Per-driver T/S values, sensitivity, acoustic offset, polarity and component list.
- One shared-source nodal solve across all driver branches.
- Per-branch response curves, coherent acoustic sum and total system input impedance.
- Manual branch-level series-chain and shunt component topology.

Not yet implemented:
- Free-form graphical circuit editor and arbitrary node routing.
- Automatic filter synthesis by target crossover frequency and order.
- Complete acoustic driver/enclosure response, baffle diffraction and directivity.
- Boxsim-equivalent maximum SPL, excursion and thermal/nonlinear modelling.
- Full macOS build and GUI runtime validation in Xcode.


## Status SpeakerLab Pro 0.9
De prototype-app bevat nu een eenvoudige filterstartwaardengenerator voor 1e/2e orde Butterworth en 2e orde Linkwitz-Riley, met een per-branch schema dat de huidige beperkte serie-/shunt-topologie afbeeldt. Dit is niet gelijk aan een volledige Boxsim-filtereditor of automatische akoestische optimalisatie. 3e/4e orde, Bessel, vrij tekenen van knooppunten en volledige akoestische alignering zijn nog niet geïmplementeerd.


## Implementatiestatus SpeakerLab Pro 1.3 (2026-12-05)

- In de huidige SwiftUI-broncode aanwezig: meerdere driverbranches, gezamenlijke elektrische netwerkanalyse, filtergenerator 1e-4e orde voor Butterworth (3e/4e orde prototypes), LR2, schema voor serie/shunt-ladder, JSON-projectopslag, SPL-/impedantiemeetimport.
- Nieuw in 1.2: gesloten-kastcompliantie en basreflexkast/poort als lineaire lumped-parameter belasting in zowel driverterminalimpedantie als akoestische respons; basreflexverliesfactoren QL, Qa en Qp; optie Vrije lucht.
- De basreflexrespons telt de voorwaartse conusvolumestroom en de tegengesteld gerichte poortvolumestroom op. De elektrische ingangsimpendantie bevat de naar de spreekspoel gereflecteerde mechanische kastbelasting.
- Kastinstellingen en verliesfactoren worden opgeslagen in project-JSON; legacy projecten krijgen standaardwaarden.
- Nieuw in 1.3: gedeeld kastvolume wordt voor de symmetrische modus verdeeld als Vb/N; een volledige gekoppelde kamerdruk-/snelheidsmatrix ontbreekt nog. Ook ontbreken baffle-diffractie, directiviteit, thermische/poortcompressie, niet-lineariteit en ruimte-effecten.
- Teststatus: `scripts/run-engine-tests.sh` slaagt met Swift 6.2.1 op Linux voor engine, filtersynthese, meerweg, kastbelasting en projectpersistentie. SwiftUI-bronbestanden zijn syntactisch geparseerd; volledige macOS SDK-typecheck, app-build en visuele controle vereisen een Mac met Xcode en zijn nog niet uitgevoerd.


## Prototype 1.3 — gedeelde kast, huidige benadering
Bij meerdere driverbranches wordt het projectkastvolume symmetrisch verdeeld als Vb/N. Dit voorkomt dat elke driver afzonderlijk het volledige volume krijgt. Het is geen volledige gekoppelde kameroplossing: verschillen in Sd, motorparameters en fase tussen branches worden nog niet via één gezamenlijke kastdruk opgelost.
