## ADDED Requirements
### Requirement: Identidade renovada
O app MUST manter o nome Comprei no Topo e usar logotipo aprovado, paleta violeta/índigo e IBM Plex Sans local; MUST NOT alterar IDs de aplicação.
#### Scenario: Identidade consistente
- GIVEN a identidade aprovada
- WHEN o app abre em tema claro ou escuro
- THEN marca, ícones e splash usam variantes legíveis e consistentes.

### Requirement: Ativos versionados
A implementação MUST usar as fontes do conceito C aprovado em assets/brand/v2, validar variantes em ambos os temas e gerar ícones Web/Android sem alterar IDs ou signing.
#### Scenario: Ícone pequeno
- GIVEN a marca v2
- WHEN renderizada em 16, 24, 32 e 48 pixels
- THEN trajetória e ponto permanecem distinguíveis, sem corte.
