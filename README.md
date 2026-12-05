# SpeakerLab Pro — prototype 1.3

Native macOS SwiftUI-startproject voor een Boxsim-achtige luidsprekerontwerper. Dit is een herimplementatie; de Windows `Boxsim.exe` is een PE32 Windows-uitvoerbaar bestand en wordt niet op macOS uitgevoerd.

## Nieuw in prototype 1.3
- Meerwegprojecten delen nu één projectkastvolume in de symmetrische benadering: het equivalente volume per driverbranch is Vb/N. Daardoor krijgt niet langer iedere driver afzonderlijk het volledige kastvolume.
- Nieuwe regressietest voor twee drivers in één gesloten kast, inclusief controle van volumeallocatie en eind-tot-eind simulatie.
- De gedeelde-kastbenadering is expliciet begrensd: dit is een symmetrische benadering voor vergelijkbare drivers die ongeveer in fase werken, nog geen volledige gekoppelde akoestische druk-/snelheidsmatrix. Bij sterk verschillende drivers of fasegedrag kan de werkelijke kastbelasting afwijken.

## Nieuw in prototype 1.2
- Kastbelasting is nu gekoppeld aan de elektrische T/S-driverberekening en de akoestische frequentierespons.
- Gesloten kast: de luchtcompliantie wordt als mechanische belasting via Sd en Bl naar de elektrische impedantie teruggekoppeld.
- Basreflex: het kleine-signaal model gebruikt kastcompliantie, poortmassa, poortweerstand en instelbare verliesfactoren QL, Qa en Qp. De berekende akoestische bijdrage omvat conus- en poortvolumestroom.
- De systeemingangsimpedantie toont nu de invloed van de gekozen kast, niet alleen de vrijelucht-driverimpedantie.
- Nieuw type "Vrije lucht" voor vergelijking met vrijeluchtmetingen.
- Kastvolume, afstemming en verliesfactoren worden in het project opgeslagen; oude projectbestanden krijgen standaardwaarden.
- Nieuwe regressietests voor gesloten en basreflexbelasting, impedantie, akoestische laagfrequent-afval en opslag van kastverliezen.
- `scripts/run-engine-tests.sh` voert de engine-, filter-, meerweg-, kast- en persistentietests uit.

## Nieuw in prototype 1.1
- Filtergenerator uitgebreid naar 1e t/m 4e orde voor laagdoorlaat en hoogdoorlaat.
- 3e- en 4e-orde Butterworth-ladderprototypes toegevoegd, met echte tussenliggende knopen en componentvolgorde.
- 2e-orde Butterworth en Linkwitz-Riley blijven beschikbaar; Linkwitz-Riley buiten 2e orde wordt bewust geweigerd in plaats van een onjuiste schakeling te suggereren.
- Validatie controleert de genormaliseerde 3e-/4e-orde overdrachtscoëfficiënten, de gegenereerde laag-/hoogdoorlaatnetwerken, gezamenlijke meerwegoplossing en JSON-persistentie.

## Nieuw in prototype 1.0
- Filternetwerk-adapter ondersteunt nu een geordende laddertopologie: seriecomponenten voeren door naar een volgende knoop; parallelcomponenten worden aangesloten op de op dat moment bereikte knoop.
- Hierdoor kunnen componentenlijsten ook tussenliggende shunts beschrijven, bijvoorbeeld L-serie / C-parallel / L-serie / C-parallel. De volgorde in de lijst is dus elektrisch betekenisvol.
- De schematische weergave toont nu de componentvolgorde en maakt onderscheid tussen serie- en parallelverbindingen.
- Er is een macOS-buildscript toegevoegd dat op een Mac met Xcode/Swift een dubbelklikbare `SpeakerLab Pro.app`-bundel maakt.

## Nieuw in prototype 0.9
- Automatische passieve filter-startwaarden per driverbranch: 1e en 2e orde, laagdoorlaat en hoogdoorlaat.
- 2e orde prototypes: Butterworth (Q = 0,707) en Linkwitz-Riley (Q = 0,5). 1e orde is het standaard 6 dB/octaaf prototype.
- Componentwaarden worden berekend met de nominale DC-weerstand Re als resistieve benadering.
- De berekende componenten worden als echte componenten in de bestaande netwerksolver geplaatst; SPL- en impedantiecurves rekenen dus de ingevoerde waarden door.
- Schematische weergave per driverbranch met de componentvolgorde; parallelcomponenten worden aangesloten op de knoop die in die volgorde is bereikt.
- Filterfunctie, orde, karakteristiek en wisselfrequentie worden per branch in het JSON-project opgeslagen. Oude projecten blijven leesbaar.
- Bestaande componenten worden alleen vervangen wanneer de gebruiker expliciet op “Bereken en vervang componenten” klikt.

## Filterberekening: belangrijke beperking
Dit zijn ideale elektrische startwaarden voor een resistieve belasting. Een echte luidspreker is geen weerstand: Re, Le en de motionele impedantie veranderen met de frequentie. Bovendien bepalen de driverrespons, gevoeligheid, baffle, akoestische offset en fase samen de akoestische overgang. De gegenereerde waarden zijn daarom geen kant-en-klaar akoestisch uitgelijnd wisselfilter. Controleer en optimaliseer ze in de berekende curves en uiteindelijk met metingen.

De generator ondersteunt 3e-/4e-orde Butterworth-ladderprototypes, maar nog geen Bessel, vrije topologie of automatische akoestische Linkwitz-Riley-uitlijning. De schematische weergave correspondeert met de huidige engine-topologie: een geordende serie/shunt-ladder met tussenliggende knopen.

## In deze versie
- Meerdere driverbranches (meerwegsystemen), elk met eigen T/S-gegevens, gevoeligheid, polariteit, akoestische offset, wisselfrequentie en componenten.
- Gezamenlijke complexe netwerksolver voor alle filtertakken; berekent per tak de respons en voor het hele systeem de akoestische som en ingangimpedantie.
- Handmatig bewerkbare condensatoren, spoelen en weerstanden; componenten kunnen serie of parallel worden geplaatst.
- Filter-startwaarden en eenvoudig schema zoals hierboven beschreven.
- Projecten openen en opslaan als JSON; oude projectbestanden worden gemigreerd. Meetgegevens en filterinstellingen blijven bewaard.
- Import van SPL- en impedantiemeetbestanden met frequentie + waarde; curves worden op logaritmische frequentie-as weergegeven.
- Gesloten-kastberekening van volume, Fc en geschatte F3; basreflex-poortlengteschatting.
- Kastinvloed in de driverimpedantie en akoestische respons: gesloten en basreflex met QL/Qa/Qp-verliesparameters.
- Meetparser accepteert komma, puntkomma, tab of spaties (bij puntkomma als scheidingsteken mag een decimale komma worden gebruikt); commentaarregels die met `#` of `*` beginnen worden genegeerd.

## Belangrijke grenzen van de simulatie
De filterengine gebruikt een klein-signaal T/S-model. De akoestische sommatie neemt de ingestelde polariteit en akoestische offset mee. De kastbelasting bevat een gesloten- en basreflexmodel; bij meerdere drivers wordt het gedeelde volume voorlopig verdeeld als Vb/N voor de symmetrische modus. Er is nog geen volledige frequentie-afhankelijke koppeling tussen alle conusvolumestromen en de gemeenschappelijke kastdruk. Baffle-diffractie, driverdirectiviteit, thermische compressie, niet-lineariteit en ruimte-effecten zijn nog niet in de respons geïntegreerd. De filtertopologie ondersteunt een geordende serie/shunt-ladder per driverbranch; er is nog geen vrij tekenbare schakeling met willekeurige knooppunten. Gebruik berekende curves als ontwerphulp en valideer metingen voordat componentwaarden definitief worden gekozen.

## Openen op een Mac
**Belangrijk:** de ZIP bevat de Swift-broncode en een buildscript, geen vooraf gebouwde `.app`. De app moet eerst op een Mac worden gebouwd. Deze ontwikkelomgeving is Linux en kan de macOS-app niet zelf compileren of testen.

Vereisten: macOS 13 of nieuwer en Xcode 15 of nieuwer.

### Eenvoudig: maak een dubbelklikbare app
1. Pak `SpeakerLabPro_1_3.zip` uit.
2. Open de uitgepakte map `SpeakerLabPro_Prototype_1_2`.
3. Open Terminal en typ `cd ` (met spatie). Sleep daarna de uitgepakte projectmap naar het Terminal-venster en druk op Enter.
4. Voer uit: `./scripts/build-macos-app.sh`
5. Na een geslaagde build staat `SpeakerLab Pro.app` in de projectmap. Dubbelklik daarop om te starten. Je kunt de app daarna naar Programma's slepen.

Het script bouwt lokaal met SwiftPM, maakt de `.app`-bundel en ondertekent deze lokaal met een ad-hoc handtekening. Dit is geen Developer ID-notarisatie; bij Gatekeeper kan het nodig zijn om via Control-klik > Open te starten.

### Alternatief: rechtstreeks vanuit Xcode
1. Start Xcode en kies **File > Open**.
2. Selecteer `Package.swift` in de uitgepakte projectmap.
3. Wacht tot Xcode de Swift Package heeft geladen.
4. Selecteer scheme `SpeakerLabPro` en klik op Run (▶).

### Alternatief: Terminal
Voer in de projectmap `swift run` uit. Dit start de SwiftPM-uitvoerbare app; voor een dubbelklikbare `.app` gebruik je het buildscript hierboven.

## Volgende ontwikkelstappen
1. Volledige gekoppelde gemeenschappelijke kastkamer (complexe druk-/snelheidsmatrix) voor meerdere drivers, plus validatie met referentiemetingen.
2. Baffle-/kastgeometrie, diffractie en directiviteit.
3. Vrije circuit-editor met echte knooppunten en een schema dat rechtstreeks uit het elektrische netwerk wordt opgebouwd.
4. Bessel-prototypes en akoestische Linkwitz-Riley-uitlijning op basis van gemeten drivercurves.
5. Uitgebreide meetimport (incl. SPL- en impedantiefase) en validatie tegen REW/ARTA/Boxsim-exporten.
6. Driverbibliotheek, projectbeheer, autosave en uiteindelijke macOS-appverpakking/signing/notarisatie.


## Engine-tests uitvoeren
Op macOS of Linux met Swift 6.2:

```bash
./scripts/run-engine-tests.sh
```

De testset compileert de rekenkern met `-warnings-as-errors`. De SwiftUI-interface vereist de macOS SDK en kan alleen op macOS met Xcode volledig worden gebouwd en getest.

## Prototype 0.3 — akoestische rekenkern (nieuw)
De nieuwe `AcousticEngine.swift` is onafhankelijk van SwiftUI en bevat:
- Complexe getallenrekening.
- T/S-driverprofiel met Fs, Qes, Qms, Qts, Vas, Re, Le, Sd, gevoeligheid, akoestische offset en polariteit.
- Vrijeluchtimpedantie als T/S-equivalent model (Re + Le + motionele tak).
- Generieke complexe knooppuntanalyse voor passieve R/C/L-netwerken.
- Per driverbranch berekende elektrische spanning, magnitude, fase en driverimpedantie.
- Akoestische fasecorrectie voor akoestische offset en ompoling.
- Logaritmische frequentieroosters.
- Afgesloten-kast alignment en Helmholtz-poortlengteschatting.

### Netwerkconventie
- `0` is massa/ground.
- `IN` (of de gekozen `inputNode`) is een ideale 1 V AC-bron.
- Elk driverbranch heeft een `outputNode`; de driverimpedantie wordt van dit knooppunt naar massa aangesloten.
- Componentwaarden worden SI opgeslagen: Ω, F en H.
- Filtercomponenten worden expliciet als verbinding tussen twee knooppunten vastgelegd. Daardoor kan een netwerk serie- en parallelverbindingen bevatten.

### Validatie en grenzen
Historische status van prototype 0.3: destijds ontbrak kastbelasting nog. In versie 1.2 is een lineair klein-signaal model voor gesloten en basreflexkasten toegevoegd (zie de actuele modelgrenzen hierboven). De solver is nog steeds geen volledige Boxsim-equivalentie; inductantie- en mechanische niet-lineariteit, thermische/poortcompressie, baffle-diffractie, directiviteit en ruimte-effecten ontbreken. De gevoeligheid wordt geïnterpreteerd als dB bij 2,83 V / 1 m; controleer de meetconditie van de datasheet. Valideer berekende curves met REW/ARTA-metingen voordat ontwerpresultaten als definitief worden gebruikt.

### Smoke test
Op macOS of Linux met Swift 6:
```sh
swiftc Sources/SpeakerLabPro/Engine/AcousticEngine.swift EngineSmokeTest.swift -o engine-smoke-test
./engine-smoke-test
```


## Functionele inventaris van het aangeleverde Boxsim.exe
Zie `BOXSIM_FEATURE_INVENTORY.md`. De inventaris is gebaseerd op herkenbare strings uit het PE32-bestand en vormt een eisenlijst; hij bewijst niet dat alle genoemde functies al zijn nagebouwd.


### Uitgevoerde controle in deze ontwikkelronde
- `AcousticEngine.swift` compileert met Swift 6.2 met warnings-as-errors.
- Smoke tests geslaagd voor een passief RC-netwerk, een bekende 8 Ω resistieve spanningsdeler, gesloten-kastberekening en drie-koloms meetimport met decimale komma's.
- `MainView.swift` is syntactisch geparseerd. Volledige SwiftUI-typecheck en app-build zijn alleen mogelijk met de macOS SDK/Xcode.


## Prototype 0.4 — akoestische sommatie (nieuw)
- Nieuw `CrossoverSolver.combinedResponse(...)` voor coherente optelling van de complexe akoestische bijdragen van alle driverbranches.
- Houdt fase, polariteit en akoestische offset mee in de optelling.
- Geeft per frequentie het gecombineerde niveau, de resulterende fase en het aantal meegenomen branches.
- Tests controleren +6,02 dB voor twee gelijke, in-fase bijdragen en vrijwel volledige uitdoving bij gelijke bijdragen met tegengestelde polariteit.

### Belangrijke beperking
De branches worden op dit moment nog afzonderlijk elektrisch opgelost. De onderlinge elektrische belasting van parallel aangesloten filterbranches wordt dus nog niet meegenomen. De akoestische optelling is daarmee een nuttige, geteste tussenstap voor fase/polariteit/offset, maar nog geen volledige meerwegfiltervoorspelling. De volgende stap is één gezamenlijk elektrisch netwerk oplossen en daarna pas de akoestische bijdragen optellen.


## Prototype 0.5 — gezamenlijk elektrisch netwerk (nieuw)
- De filterbranches worden nu samen in één knooppuntanalyse opgelost.
- Alle componenten worden samengevoegd; iedere driverimpedantie wordt als belasting op zijn uitgangsknooppunt aangesloten.
- Gedeelde knooppunten en parallel aangesloten drivers beïnvloeden daardoor elkaars elektrische spanning.
- De akoestische bijdragen worden daarna coherent opgeteld, inclusief polariteit en akoestische offset.
- Extra test: twee 8 Ω-drivers op één gedeeld uitgangsknooppunt met één gemeenschappelijke 8 Ω-serieweerstand. De verwachte spanning is 1/3 V; beide driveruitgangen worden hierop gecontroleerd.

### Resterende modelgrenzen
De bron is nog een ideale 1 V-bron. Het driverimpedantiemodel betreft vrijelucht T/S-klein-signaal. Kastbelasting, baffle/diffractie, directiviteit, thermische compressie, niet-lineariteit en ruimte-effecten ontbreken nog. De filternetwerken moeten worden ingevoerd met consistente knooppuntnamen; componenten met dezelfde knooppuntnamen zijn elektrisch met elkaar verbonden.


## Prototype 0.6 — projectopslag van meetgegevens
- SPL-meetpunten en impedantiemeetpunten worden nu samen met het project opgeslagen.
- Fasegegevens per meetpunt blijven behouden.
- Bij het openen van een project worden beide meetreeksen teruggezet in de grafieken.
- Projectdecodering is achterwaarts compatibel gemaakt: JSON-projecten van vóór 0.6 zonder meetreeksen blijven openen met lege meetreeksen.
- De projectmodellen zijn uit de SwiftUI-app-entrypoint gehaald naar `ProjectModels.swift`, zodat de opslaglogica onafhankelijk getest kan worden.

### Test
`project_persistence_smoke.swift` controleert het openen van een oud projectbestand, het bewaren van filteronderdelen en een volledige round-trip van SPL-/impedantiemeetpunten inclusief fase. De test is met Swift 6.2 gecompileerd en uitgevoerd.


## Prototype 0.6 — projectopslag van meetgegevens
- SPL-meetpunten en impedantiemeetpunten worden samen met het project opgeslagen.
- Fasegegevens per meetpunt blijven behouden.
- Bij het openen van een project worden beide meetreeksen teruggezet in de grafieken.
- Projectdecodering is achterwaarts compatibel gemaakt: JSON-projecten van vóór 0.6 zonder meetreeksen blijven openen met lege meetreeksen.
- De projectmodellen zijn uit de SwiftUI-app-entrypoint gehaald naar `ProjectModels.swift`, zodat de opslaglogica onafhankelijk getest kan worden.

### Test
`project_persistence_smoke.swift` controleert het openen van een oud projectbestand, het bewaren van filteronderdelen en een volledige round-trip van SPL-/impedantiemeetpunten inclusief fase. De test is met Swift 6.2 gecompileerd en uitgevoerd.


## Prototype 0.7 — eerste koppeling van de filterengine aan de interface
- Het tabblad Wisselfilter bouwt nu een echte `CrossoverNetwork` uit de ingevoerde driver- en componentgegevens.
- De ingevoerde T/S-set is uitgebreid met Qes, Qms, Le, gevoeligheid en akoestische offset. Oudere projecten zonder deze velden blijven leesbaar; ontbrekende Qes wordt afgeleid uit de aanwezige Qts en de fallback-Qms.
- Componentwaarden worden naar SI-eenheden omgerekend. Ondersteund: Ω/kΩ, F/mF/µF/uF/nF/pF en H/mH/µH/uH.
- Seriecomponenten vormen een keten in de volgorde van de componentenlijst. Parallelcomponenten worden als shunt van de uitgang naar massa aangesloten.
- De grafieken tonen nu de berekende SPL-respons en de elektrische systeemingangsimpedantie. Een bestaande gesloten-kastcurve blijft als afzonderlijke theoretische grafiek beschikbaar.
- De impedantie van het netwerk wordt berekend aan de ingang van de volledige schakeling, niet alleen als losse driverimpedantie.

### Modelgrenzen en aandachtspunten
- De interface koppelt op dit moment één driver en één filtertak aan de engine. Meerdere onafhankelijke driverbranches en 2-/3-/4-weg akoestische sommen moeten nog als projectfunctie worden toegevoegd.
- De topologie van deze eerste interface is bewust beperkt: serieschakeling in één keten en parallel/shunt-componenten over de driver. Een vrij tekenbaar schema met willekeurige knooppunten is nog niet aanwezig.
- De driverimpedantie is een klein-signaal vrijelucht T/S-benadering. Kastbelasting, baffle-diffractie, directiviteit, thermische compressie en niet-lineariteit ontbreken nog.
- Gevoeligheid wordt geïnterpreteerd als dB bij 2,83 V / 1 m. Controleer de meetconditie van de datasheet, vooral bij drivers met afwijkende impedantie.

### Tests 0.7
`adapter_smoke/main.swift` test legacy-projectdecodering, eenhedenconversie, SPL-berekening, ingangsimpendantie en het effect van serie- en parallelcomponenten. De engine- en adaptertests compileren met Swift 6.2 en `-warnings-as-errors`. De SwiftUI-bronbestanden zijn syntactisch geparseerd; een volledige macOS/Xcode-build is in deze Linux-omgeving niet beschikbaar.


## Prototype 0.8 — multi-driver / multiway project model
- A project now stores an array of independent driver branches. Each branch has its own driver T/S data, crossover target reference, acoustic offset, polarity and filter component list.
- The solver receives all branches together on one shared amplifier input. Every branch has unique internal node names; branches only share amplifier input and ground unless their topology is explicitly expanded later.
- Electrical branch loads are solved together, so the input impedance reflects all connected branches and their passive networks.
- Per-driver acoustic responses are shown separately. The total curve is the coherent complex sum, including polarity and acoustic offset.
- The Units tab allows adding/removing drivers, editing their T/S data and entering each branch's components.
- Old 0.7-and-earlier project files migrate their single driver and component list into the first branch. The legacy fields are still written for compatibility with older builds.
- The enclosure panel and the original driver panel continue to use branch 1 as the primary unit.

### Current limitations (important)
- The per-branch crossover frequency is a target/reference field only. The electrical filter response is determined by the actual component values, not by this target field.
- The supported branch topology is currently a series chain plus shunt components from that branch's output to ground. It is not yet a freely editable arbitrary circuit schematic.
- No automatic component synthesis from crossover frequency/order yet; no true 2nd/3rd/4th-order filter wizard.
- The SPL calculation is still the existing small-signal driver sensitivity/voltage model with phase and offset. Enclosure acoustic transfer, baffle diffraction, directivity, thermal compression and nonlinear effects are not yet integrated.
- The system input impedance is calculated across all parallel branches and their component networks.

### Tests 0.8
`multiway_smoke/main.swift` tests:
- Two branches sharing one amplifier source.
- Coherent +6.02 dB summation for two equal in-phase drivers.
- Cancellation for reversed polarity.
- Unique internal branch nodes.
- Series/shunt component conversion and complete-system input impedance.
- Legacy 0.7 project migration and 0.8 project round-trip persistence.

Swift engine, adapter and data model tests compile with Swift 6.2 and `-warnings-as-errors`. SwiftUI sources are syntax-parsed; a full Xcode/macOS build still requires a Mac with Xcode.


## Release 0.8 — wat is nu daadwerkelijk beschikbaar?
De app-broncode bevat nu een projectmodel voor meerdere driver-/filtertakken, een gedeelde elektrische netwerkanalyse, afzonderlijke takcurves en een complexe totaalsom. In de interface kun je units toevoegen/verwijderen en per unit T/S-data, polariteit, offset en filtercomponenten invoeren.

De ingestelde doel-wisselfrequentie wordt bewaard als ontwerpnotitie; de simulatie gebruikt de werkelijke componentwaarden. Automatische filterdimensionering en een vrij tekenbaar schema zijn nog niet onderdeel van deze release.


## Prototype 0.9 — filterstartwaarden en schema
### Testuitkomsten
- Filterformules: geslaagd voor 1e-orde laag-/hoogdoorlaat en 2e-orde Butterworth/Linkwitz-Riley.
- Controle van de berekende Q-factor en resonantiefrequentie: geslaagd.
- Topologiecontrole: serie-element gevolgd door parallelcomponent voor 2e orde; geslaagd.
- Ongeldige frequentie, impedantie en niet-ondersteunde orde worden geweigerd.
- Project round-trip: nieuwe filterkeuzes en wisselfrequentie blijven bewaard; legacy JSON-migratie blijft werken.
- Bestaande engine- en meerwegregressietests blijven geslaagd.

De SwiftUI-bron is syntactisch geparseerd. Een volledige macOS-appbuild en visuele controle vereisen Xcode en de macOS SDK; die zijn in deze Linux-omgeving niet beschikbaar.

## Installatiepakket 1.3 (bijgewerkt)

Het ZIP-installatiepakket bevat `Install.command`. Dit bouwt de SwiftUI-app op de
Mac zelf en installeert deze in `/Applications`, of in `~/Applications` als de
systeemmap niet schrijfbaar is. De installer controleert macOS 13+, de Swift-toolchain
en de macOS SDK. Bij een update wordt de vorige app tijdelijk bewaard en alleen
vervangen nadat de nieuwe app is gekopieerd en gecontroleerd.

Dit is nadrukkelijk geen vooraf gebouwde DMG: voor de build zijn Xcode of Apple
Command Line Tools en de macOS SDK op de Mac nodig. De app is ad-hoc ondertekend,
niet Developer ID ondertekend en niet door Apple genotariseerd.

## Automatische macOS-build (Apple Silicon)
De map `.github/workflows` bevat een GitHub Actions-workflow die op een Apple
Silicon macOS-runner de engine-tests uitvoert, de native app bouwt en een
gecontroleerd DMG-bestand maakt. Zie `CI_MAC_BUILD_NL.txt` voor de inrichting.

Lokaal kun je na het bouwen ook `./scripts/package-dmg.sh` uitvoeren. Dit maakt
`SpeakerLabPro-1.3-macOS-<architectuur>.dmg`. De huidige ad-hoc ondertekening is
niet hetzelfde als Developer ID-ondertekening en Apple-notarisatie.
