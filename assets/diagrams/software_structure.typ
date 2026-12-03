#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge
#import "@local/stddoc:1.0.1"

#let box-name(title, subtitle) = align(center)[
  *#title* \
  #text(size: 0.8em, subtitle)
]

#let test-stroke = 0.6pt + stddoc.black
#let new-stroke = (paint: stddoc.black, thickness: 0.6pt, dash: "dashed")

#let diagram = scale(80%, reflow: true)[
  #diagram(
    node-stroke: 0.6pt,
    node-corner-radius: 5pt,
    node-inset: 8pt,
    edge-stroke: 0.6pt,
    spacing: (0.8em, 3em),

    // application and core
    node((2.5, 0), box-name("Pinpoint", "Anwendung"), fill: stddoc.white, name: <app>),
    node((2.5, 1), box-name("TestRunner", "führt die Tests aus"), fill: stddoc.teal, name: <runner>),
    node((2.5, 2), box-name("TestCase", "Schnittstelle: setup / run / teardown"), fill: stddoc.teal, name: <testcase>),
    node((4.5, 0), box-name("ReportGenerator", "Konsole / Log-Datei"), fill: stddoc.green, name: <report>),

    // tests, each one implements TestCase
    node((0, 3), [*Communication*], fill: stddoc.cyan, name: <t0>),
    node((1, 3), [*Digital IO*], fill: stddoc.cyan, name: <t1>),
    node((2, 3), [*Analog IO*], fill: stddoc.cyan, name: <t2>),
    node((3, 3), [*Pull Resistors*], fill: stddoc.cyan, name: <t3>),
    node((4, 3), [*Walking One*], fill: stddoc.cyan, name: <t4>),
    node((5, 3), [*Neuer Test*], stroke: new-stroke, name: <t5>),
    node(enclose: (<t0>, <t5>), inset: 8pt, stroke: (paint: stddoc.blue, dash: "dotted"), name: <tests>),

    // hardware
    node((2.5, 4), box-name("IoBrick", "Hardware-Abstraktion"), fill: stddoc.denim, name: <iobrick>),
    node((2.5, 5), box-name("IO-Bricks", "Tester + Testee"), fill: stddoc.white, name: <hw>),

    edge(<app>, <runner>, "-|>", [startet]),
    edge(<app>, <report>, "-|>", [Testbericht]),
    edge(<runner>, <testcase>, "-|>", [ruft auf]),

    edge(<t0>, <testcase>, "-|>", [implementiert], label-side: left, label-pos: 0.4, label-sep: 1em),
    edge(<t1>, <testcase>, "-|>"),
    edge(<t2>, <testcase>, "-|>"),
    edge(<t3>, <testcase>, "-|>"),
    edge(<t4>, <testcase>, "-|>"),
    edge(<t5>, <testcase>, "-|>", stroke: new-stroke),

    edge(<tests>, <iobrick>, "-|>", [steuert / liest IOs]),
    edge(<iobrick>, <hw>, "<|-|>", [CANopen (SDO)]),
  )
]
