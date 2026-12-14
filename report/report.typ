#import "./metadata.typ": *
#import "./tail/bibliography.typ": *
#import "./tail/glossary.typ": *
#show: make-glossary
#register-glossary(entry-list)

//-------------------------------------
// Template config
//
#show: report.with(
  option: option,
  doc: doc,
  date: date,
  display: display,
  tableof: tableof,
  fonts: fonts,
)

// Custom design for inline code
#show raw.where(block: false): box.with(
  fill: luma(240),
  inset: (x: 3pt, y: 0pt),
  outset: (y: 3pt),
  radius: 2pt,
)
#show raw: set text(weight: "regular")

//-------------------------------------
// Content
//
// Two-column layout, like a scientific paper, to fit the 8-page limit
#set page(margin: 1.5cm, columns: 2)
#set columns(gutter: 0.6cm)
#set text(size: 10.1pt)

// Inline heading numbers: the template puts them in the margin, which overlaps the gutter
#let hnum(it) = if it.numbering != none { numbering(it.numbering, ..counter(heading).at(it.location())) + h(0.5em) }
#show heading.where(level: 1): it => block(above: 1.4em, below: 0.8em, text(size: 14pt, weight: "bold")[#hnum(it)#it.body])
#show heading.where(level: 2): it => block(above: 1.2em, below: 0.7em, text(size: 11pt, weight: "bold")[#hnum(it)#it.body])
#show heading.where(level: 3): it => block(above: 1em, below: 0.6em, text(size: 10pt, weight: "bold", style: "italic")[#hnum(it)#it.body])

#include "./main/01-intro.typ"
#include "./main/02-state-of-the-art.typ"
#include "./main/03-design.typ"
#include "./main/04-implementation.typ"
#include "./main/05-validation.typ"
//#pagebreak()
#include "./main/06-conclusion.typ"

//#heading(numbering:none, outlined: false)[] <sec:end>

// Bibliography and appendix in one column
#set page(columns: 1)

//-------------------------------------
// Glossary
//
#make_glossary(gloss: gloss, title: i18n("gloss-title", lang: option.lang))

//-------------------------------------
// Bibliography
//
#make_bibliography(bib: bib, title: i18n("bib-title", lang: option.lang))


//-------------------------------------
// Appendix
//
#if appendix == true {
  [
    #counter(heading).update(0)
    #set heading(numbering: "A")
    #include "./tail/a-appendix.typ"
  ]
}
