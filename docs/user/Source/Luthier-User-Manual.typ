// Luthier — User Manual (Typst source)
// Compile: ../compile-en.sh

#import "theme.typ": apply-theme, callout, cover, sommaire, shot

#show: apply-theme.with(lang: "en")

// —— Page 1: cover ——
#cover(
  product: "LUTHIER",
  subtitle: "User Manual",
)

#pagebreak()

// —— Page 2: Lexicon callout + Contents ——
#callout[
  #strong[Lexicon.] Technical terms and acronyms used in this manual
  are explained at the end of the document, in the #link(<lexicon>)[lexicon].
  You can return to it at any time.
]

#v(1.1em)
#sommaire(title: "Contents")

#pagebreak()

// —— Manual body ——
#include "en.typ"
