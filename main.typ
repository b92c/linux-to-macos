#import "template/book.typ": appendices, book

#show: book.with(
  title: "Linux para macOS",
  subtitle: "Guia Definitivo de Engenharia, Arquitetura e Operações",
  author: "Projeto linux-to-macos",
  version: "v1.0.0",
  target-os: "macOS 15+ (Sequoia) / Apple Silicon (ARM64)",
)

#include "src/cap01-arquitetura.typ"
#include "src/cap02-diretorios.typ"
#include "src/cap03-pacotes.typ"
#include "src/cap04-launchd.typ"
#include "src/cap05-processos.typ"
#include "src/cap06-terminal.typ"
#include "src/cap07-automacao-rede.typ"
#include "src/cap08-containers.typ"

#show: appendices

#include "src/apendice-a-cheatsheet.typ"
#include "src/apendice-b-bootstrap.typ"
#include "src/apendice-c-troubleshooting.typ"
