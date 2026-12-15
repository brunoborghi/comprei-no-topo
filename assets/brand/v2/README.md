# Identidade v2.0 — Topo em Destaque

Conceito C aprovado pelo mantenedor em 2026-12-14. Os SVGs versionados preservam a trajetória ascendente, o vale e o ponto destacado. O símbolo simplificado atende campos escuros pequenos. A variante para fundo claro e as duas monocromáticas têm o mesmo enquadramento.

O app compõe a assinatura em IBM Plex Sans. A assinatura institucional prevê “comprei no topo.” e “INTELIGÊNCIA PATRIMONIAL”. Splash e barra lateral preservam o nome Comprei no Topo por extenso. O contexto da carteira permanece separado da marca.

## Ativos locais e licenças

- [IBM Plex Sans](https://github.com/IBM/plex/tree/ba3013d72a8419a22c758cc51c44e04ac7ea565b/packages/plex-sans) em `assets/fonts/plex/`. Fontes completas TTF de `fonts/complete/ttf` nos pesos Regular, Medium, SemiBold e Bold, sem alteração. [SIL OFL 1.1](../../fonts/plex/LICENSE.txt).
- [Lucide Static 1.92.0](https://www.npmjs.com/package/lucide-static/v/1.92.0) em `assets/icons/lucide/`. SVGs monitor, sun, moon, search, plus e check com espessura 1,75 no viewBox de 24. [ISC e MIT para os derivados Feather](../../icons/lucide/LICENSE.txt).
- As duas licenças acompanham o bundle e o registro de licenças do Flutter. O PDF histórico continua usando Plus Jakarta Sans Regular.

## Regeneração

Com Inkscape, Python 3 e Pillow instalados, rode `python3 tool/render_brand_assets.py` na raiz. O script gera PNG e ICO para Web, splash e ícones legados e adaptativos do Android. Ele verifica os pixels visíveis nas áreas seguras de 66 dp no Android e de 80% na PWA. O fundo adaptativo é `#151126`.

Confira as referências da marca em `test/goldens/brand.png` e os tokens em `test/design_system_test.dart`.
