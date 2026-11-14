#import "../metadata.typ": *

#let entry-list = ()

#let make_glossary(
  gloss: true,
  title: i18n("gloss-title", lang: option.lang),
) = {
  if entry-list.len() == 0 { return }
  [
    #if gloss == true {
      [
        #pagebreak()
        #set heading(numbering: none)
        = #title <sec:glossary>
        #print-glossary(
          entry-list,
          // show all term even if they are not referenced, default to true
          show-all: false,
          // disable the back ref at the end of the descriptions
          disable-back-references: false,
        )
      ]
    } else {
      [
        #set text(size: 0pt)
        #title <sec:glossary>
        #print-glossary(
          entry-list,
          // show all term even if they are not referenced, default to true
          show-all: false,
          // disable the back ref at the end of the descriptions
          disable-back-references: false,
        )
      ]
    }
  ]
}
