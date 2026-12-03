
#import "@preview/mannot:0.4.0": *
#import "@preview/dashy-todo:0.1.3": todo


= Software



== Konzept

Die grundlegende Idee hinter der Software ist die Modularität. Jeder Test ist ein eigenständiges Modul, welches unabhängig von den anderen Tests eingebunden und ausgeführt werden kann.
Neue Tests sollen in Zukunft einfach ergänzt werden können, ohne dass dafür der restliche Teil der Software angepasst werden muss.

Dieser Ansatz ergibt sich direkt aus den Anforderungen. Diese sind priorisiert: Die Pflichtanforderungen (Priorität 1) wie die Kommunikation und das Testen der digitalen IOs müssen zuerst umgesetzt werden, die Wunschanforderungen (Priorität 2 und 3) wie das Testen der analogen Eingänge oder der Pull-Widerstände folgen danach.
Die Tests werden somit schrittweise hinzugefügt. Ebenso soll es nach Abschluss des Projekts möglich sein, weitere Prüfungen zu ergänzen, ohne die bestehenden Tests zu gefährden.

Aus dieser Idee ergeben sich die folgenden Grundsätze:

- *Gleicher Ablauf für alle Tests:* Jeder Test folgt demselben Ablauf: Die IO-Bricks werden vorbereitet, der Test wird durchgeführt und die IO-Bricks werden anschliessend wieder in einen sicheren Zustand versetzt. Die Software führt alle vorhandenen Tests nacheinander aus, ohne die einzelnen Tests im Detail zu kennen. Ein neuer Test muss deshalb nur erstellt und in die Liste der Tests aufgenommen werden.

- *Unabhängige Tests:* Jeder Test stellt seinen Ausgangszustand selbst her und ist nicht davon abhängig, in welchem Zustand ein vorheriger Test die IO-Bricks hinterlassen hat. Setzt ein Test voraus, dass ein anderer Test bestanden wurde, wird der vorausgesetzte Test als kritisch eingestuft. Schlägt ein kritischer Test fehl, beispielsweise die Kommunikation, wird der Testdurchlauf abgebrochen.

- *Fehlerisolation:* Ein unerwarteter Fehler, beispielsweise ein Kommunikationsabbruch, betrifft nur den jeweiligen Test. Die Software stürzt dabei nicht ab, sondern hält den Fehler im Testergebnis fest.

- *Trennung von Testlogik, Hardware und Ausgabe:* Die Tests steuern den IO-Brick nicht direkt über CANopen an, sondern über eine Hardware-Abstraktion. Ebenso geben die Tests ihre Ergebnisse nicht selbst aus. Änderungen an der Schnittstelle des IO-Bricks oder am Ausgabeformat haben so keinen Einfluss auf die Tests.

- *Einheitliche Testergebnisse:* Alle Tests erfassen ihre Ergebnisse in derselben Form, mit Status, betroffenem IO und IO-Brick sowie Soll- und Istwert. Daraus lässt sich für jeden IO-Brick ein eindeutiges Gesamtergebnis ableiten.



#pagebreak()


== Aufbau

Die Software, mit dem Namen *pinpoint*, ist komplett in Python @ref_python, als eine Kommandozeilenanwendung, geschrieben.
Die Software führt alle Tests aus dem Kapitel Testszenarien automatisch nacheinander aus und gibt am Ende ein Testergebnis pro Brick aus.
Die Software läuft dabei unter Linux und Windows.

Die Software ist in mehrere Module aufgeteilt, welche jeweils eine klar abgegrenzte Aufgabe übernehmen. @fig_software_aufbau zeigt die Module und deren Zusammenhang.

#figure(caption: "Aufbau der Software")[
    #import "../assets/diagrams/software_structure.typ": diagram
    #diagram
] <fig_software_aufbau>

#figure(
    caption: "Module der Software",
    table(
        columns: (auto, 1fr),
        align: left,
        table.header([*Modul*], [*Aufgabe*]),
        [`app`],        [Bedienung und Ablauf: Einlesen des QR-Codes, Starten der Tests und Ausgabe der Ergebnisse (```py Pinpoint```)],
        [`core`],       [Schnittstelle der Tests (```py TestCase```), Ausführung der Tests (```py TestRunner```) und Erfassung der Ergebnisse (```py TestResult```, ```py TestReport```)],
        [`tests`],      [Die einzelnen Tests, ein Test pro Klasse],
        [`hardware`],   [Hardware-Abstraktion des IO-Bricks (```py IoBrick```), einzige Stelle mit Zugriff auf die CANopen-Objekte],
        [`reporting`],  [Darstellung und Speicherung der Testergebnisse (Konsole, Log-Datei)],
    )
)

Ein Modul greift dabei nur über definierte Schnittstellen auf ein anderes Modul zu. Durch diese Trennung wirken sich Änderungen nur lokal aus. Ändert sich beispielsweise das Objektverzeichnis (@EDS) des IO-Bricks, muss nur die Klasse ```py IoBrick``` angepasst werden. Die Tests selbst bleiben unverändert, da sie den IO-Brick ausschliesslich über dessen Methoden ansteuern.


=== Testschnittstelle

Alle Tests erben von der abstrakten Klasse ```py TestCase```. Diese gibt die drei Schritte eines Tests vor:

- `setup()`: Bringt die IO-Bricks in den für den Test benötigten Ausgangszustand.
- `run()`: Führt den eigentlichen Test durch und hält die Ergebnisse fest. Diese Methode muss jeder Test implementieren.
- `teardown()`: Versetzt die IO-Bricks nach dem Test wieder in einen sicheren Zustand, beispielsweise alle IOs als Eingang.

Zusätzlich besitzt jeder Test einen Namen (```py name```) und die Angabe, ob er als kritisch eingestuft ist (```py critical```).
Über den ```py TestContext``` erhält jeder Test Zugriff auf die beiden IO-Bricks: den Tester, welcher als Referenz fest in der Testvorrichtung bleibt, und den Testee, welcher geprüft und bei jedem Durchlauf ersetzt wird.


=== Ausführung der Tests

Der ```py TestRunner``` erhält eine Liste von Tests und führt diese nacheinander aus. Er kennt dabei nur die Schnittstelle ```py TestCase``` und nicht die einzelnen Tests. Welche Tests in welcher Reihenfolge ausgeführt werden, wird einzig durch diese Liste bestimmt.

Schlägt ein als kritisch eingestufter Test fehl, werden die nachfolgenden Tests nicht mehr ausgeführt und als `SKIPPED` markiert.

Tritt während eines Tests eine unerwartete Exception auf, fängt der ```py TestRunner``` diese ab. Der Test wird als `ERROR` markiert und der Traceback für die Diagnose im Testergebnis festgehalten. `teardown()` wird dabei in jedem Fall ausgeführt, damit die IO-Bricks in einem sicheren Zustand bleiben. Die übrigen Tests werden weiterhin ausgeführt, sofern es sich nicht um einen kritischen Test handelt.


=== Erfassung der Testergebnisse

Die Tests halten ihre Ergebnisse als einzelne Befunde (```py Finding```) im ```py TestResult``` fest. Ein Befund besteht aus:

- dem Status (`PASSED`, `SKIPPED`, `FAILED` oder `ERROR`)
- einer Meldung, beispielsweise dem betroffenen IO
- den betroffenen IO-Bricks
- dem Soll- und Istwert, sofern vorhanden

Der Status eines Tests (```py TestResult```) und des gesamten Testdurchlaufs (```py TestReport```) entspricht jeweils dem schlechtesten Status aller Befunde. Ein Testdurchlauf ist somit nur dann bestanden, wenn alle Befunde bestanden sind.
Da jeder Befund den betroffenen IO-Bricks zugeordnet ist, wird aus dem Testdurchlauf für jeden IO-Brick ein eigener Bericht erstellt.

Die Ausgabe der Berichte übernimmt die abstrakte Klasse ```py ReportGenerator```. Aktuell bestehen zwei Umsetzungen: ```py ConsoleReportGenerator``` für die Ausgabe auf der Konsole und ```py LogReportGenerator``` für das Speichern als Log-Datei (siehe Kapitel Testergebnis).
Ein weiteres Ausgabeformat kann als zusätzliche Klasse ergänzt werden, ohne die Tests anzupassen.


=== Hardware Abstraktion

Der IO-Brick wird in der Software als einzelne Klasse ```py class IoBrick``` dargestellt. Diese verfügt über Methoden um die Funktionen des IO-Bricks zu verwenden.

Beispielsweise kann so wie folgt ein IO angesteuert werden.
```python
brick = IoBrick(...)
brick.set_io_dir(IoBrick.Bank.A, 0, IoBrick.Direction.OUTPUT)   # Set IO A0 to OUTPUT
brick.set_io_level(IoBrick.Bank.A, 0, IoBrick.Level.HIGH)       # Set IO A0 to HIGH
```

Der IO-Brick #todo()[UML Diagramm IO-Brick klasse] verfügt über Konfigurationsdaten und Metadaten welche beim erstellen

==== Schnittstelle

Der IO-Brick wird direkt über CAN angesteuert dazu steht ein @EDS\-File zur Verfügung



#pagebreak()


=== Integration eines neuen Tests

Ein neuer Test wird in zwei Schritten in die Software integriert:

+ Im Ordner `tests/` wird eine neue Klasse erstellt, welche von ```py TestCase``` erbt. Darin werden der Name und die Einstufung (kritisch oder nicht) festgelegt sowie die Methode `run()` implementiert. `setup()` und `teardown()` werden nach Bedarf überschrieben.
+ Der Test wird in die Testliste der Klasse ```py Pinpoint``` eingetragen. Die Position in der Liste bestimmt, wann der Test ausgeführt wird.

#figure(
    kind: "Codeausschnitt",
    supplement: [Codeausschnitt],
    caption: "Beispiel eines neuen Tests",
    [
```python
class ExampleTest(TestCase):
    name = "Example"
    critical = False    # True: a failure aborts the remaining tests

    @override
    def setup(self, ctx):
        ctx.tester.set_io_dir(IoBrick.Bank.A, 0, IoBrick.Direction.OUTPUT)
        ctx.tester.set_io_level(IoBrick.Bank.A, 0, IoBrick.Level.HIGH)

    @override
    def run(self, ctx, result):
        measured = ctx.testee.get_io(IoBrick.Bank.A, 0)
        if measured == IoBrick.Level.HIGH:
            result.add_pass("A0 OK", bricks=ctx.bricks)
        else:
            result.add_fail("A0 stuck LOW", bricks=ctx.bricks,
                            expected=IoBrick.Level.HIGH, measured=measured)

    @override
    def teardown(self, ctx):
        for brick in ctx.bricks:
            brick.set_dir(IoBrick.Direction.INPUT)
```
    ]
)

#figure(
    kind: "Codeausschnitt",
    supplement: [Codeausschnitt],
    caption: "Eintragen des neuen Tests in die Testliste",
    [
```python
self.__tests = [
    CommunicationTest(),
    DigitalIoLoopbackTest(),
    AnalogIoLoopbackTest(),
    WalkingOneTest(),
    PullResistorTest(),
    ExampleTest(),          # new test
]
```
    ]
)

Weitere Anpassungen sind nicht notwendig. Der ```py TestRunner```, die übrigen Tests und die Ausgabe bleiben unverändert. Die Befunde des neuen Tests erscheinen automatisch in der Konsolenausgabe und in der Log-Datei.
Benötigt ein neuer Test eine Funktion des IO-Bricks, welche noch nicht vorhanden ist, wird diese als zusätzliche Methode in der Klasse ```py IoBrick``` ergänzt.


#pagebreak()


== Ablauf

Das unten dargestellte Sequenzdiagramm stellt den Ablauf der Software dar.

#figure(caption: "Sequenzdiagramm Software")[
    #import "../assets/diagrams/software_sequence_diagram.typ": diagram
    #diagram
]


#pagebreak()



== Testergebnis

Die Testergebnisse können auf der Konsole ausgegeben werden oder in Dateien abgespeichert werden.


=== Datei

Toradex verwendet bereits einen fest definierten Dateinamen für Log-Dateien.
Der Dateiname besteht dabei aus folgenden Komponenten:
- Seriennummer (z.B. `09100480`)
- Produkt-ID und Version (z.B. `02371100`) 
- Testdatum und Zeit im format `YYYYMMDDhhmmss` (z.B `20260924075825`)
- Kriterium PASS: `P` oder FAIL: `F`


Zusammengesetzes Beispiel:
$
    markul("09100480", #red, stroke: #1pt, #<mannot_serial>)"-"markul("02371100", #blue, stroke: #1pt, #<mannot_product_id>)"-"markul("20260924075825", #green, stroke: #1pt, #<mannot_date>)"-"markul("F", #purple, stroke: #1pt, #<mannot_pass_fail>)".log"

    #annot(<mannot_serial>)[Seriennummer]
    #annot(<mannot_product_id>)[Produkt-ID]
    #annot(<mannot_date>)[Datum & Zeit]
    #annot(<mannot_pass_fail>)[Kriterium]
$
