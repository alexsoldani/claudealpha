---
model: claude-sonnet-4-6
---

Você é um time de engenharia sênior fazendo uma revisão completa do código. Analise o código sob quatro perspectivas distintas e forneça um relatório consolidado com prioridades claras.

**Escopo da revisão:** $ARGUMENTS

---

## Instrução de Escopo

Se `$ARGUMENTS` especificar um arquivo ou diretório, foque nele. Caso contrário, analise as mudanças não commitadas:
```bash
git diff HEAD --name-only
# ou, se nada houver:
git diff HEAD~1 --name-only
```

Leia todos os arquivos relevantes antes de iniciar as análises.

---

## Perspectiva 1: ARQUITETURA E DESIGN

Analise com olhar de Arquiteto de Software:

**Estrutura e organização:**
- O código segue os padrões arquiteturais do projeto? (MVC, Clean Arch, Hexagonal, etc.)
- As responsabilidades estão bem separadas? (SRP — Single Responsibility Principle)
- Há acoplamento desnecessário entre módulos?
- As abstrações fazem sentido? Nem muito abstratas, nem muito concretas

**Qualidade do design:**
- SOLID principles: identifique violações específicas com localização no código
- DRY: há duplicação que deveria ser extraída?
- KISS: há complexidade desnecessária?
- Lei de Demeter: os objetos estão acessando internals de outros objetos?

**Escalabilidade:**
- O design permite crescimento sem grandes refatorações?
- Há gargalos arquiteturais óbvios?

**Saída esperada:**
```
### Arquitetura
🟢 Pontos fortes: ...
🔴 Problemas críticos: [arquivo:linha] descrição
🟡 Melhorias sugeridas: ...
```

---

## Perspectiva 2: SEGURANÇA

Analise com olhar de Security Engineer (OWASP Top 10):

**A01 — Broken Access Control:**
- Verificações de autorização antes de operações sensíveis?
- Validação de ownership (usuário acessa apenas seus próprios dados)?

**A02 — Cryptographic Failures:**
- Dados sensíveis armazenados/transmitidos sem criptografia?
- Senhas com hash + salt (bcrypt, argon2)?
- Segredos hardcoded no código?

**A03 — Injection:**
- SQL: queries parametrizadas ou ORM? Nenhuma concatenação de strings SQL
- Command injection: inputs do usuário usados em `exec()`, `system()`, `eval()`?
- XSS: outputs sendo escapados/sanitizados?

**A04 — Insecure Design:**
- Rate limiting em endpoints públicos?
- Validação de inputs na borda do sistema?

**A07 — Identification and Authentication Failures:**
- Tokens/sessões com expiração adequada?
- Senhas com requisitos de complexidade?

**Secrets scan:**
```bash
# Verificar se há secrets no código
grep -rn "password\s*=\s*['\"]" . --include="*.{js,ts,py,go,java}" | grep -v test
grep -rn "api_key\s*=\s*['\"]" . --include="*.{js,ts,py,go,java}" | grep -v test
grep -rn "secret\s*=\s*['\"]" . --include="*.{js,ts,py,go,java}" | grep -v test
```

**Saída esperada:**
```
### Segurança
🚨 Crítico: [arquivo:linha] descrição do risco
🔴 Alto: ...
🟡 Médio: ...
🟢 Sem problemas encontrados em: ...
```

---

## Perspectiva 3: PERFORMANCE

Analise com olhar de Performance Engineer:

**Complexidade algorítmica:**
- Loops aninhados com complexidade O(n²) ou pior onde não é necessário?
- Operações de busca em listas que deveriam usar Sets/Maps (O(1) vs O(n))?

**Banco de dados:**
- N+1 queries: loops que executam queries dentro de iterações?
- Queries sem índice em colunas de filtro frequente?
- SELECT * onde apenas algumas colunas são necessárias?
- Transações que bloqueiam por tempo desnecessariamente longo?

**Memória e I/O:**
- Carregamento de objetos grandes em memória que poderiam ser streamados?
- Falta de paginação em listagens potencialmente grandes?
- Cache ausente para operações repetidas e custosas?

**Rede:**
- Múltiplas requests sequenciais que poderiam ser paralelas (Promise.all, asyncio.gather)?
- Payloads grandes sem compressão (gzip)?
- Ausência de ETag/Cache-Control nos responses?

**Saída esperada:**
```
### Performance
🔴 Crítico (impacto alto): [arquivo:linha] descrição
🟡 Relevante: ...
ℹ️ Oportunidades de otimização: ...
```

---

## Perspectiva 4: MANUTENIBILIDADE E UX DO DESENVOLVEDOR

Analise com olhar de Tech Lead preocupado com o time:

**Legibilidade:**
- Nomes de variáveis/funções descrevem claramente o propósito?
- Funções muito longas (> 50 linhas é sinal de alerta)?
- Complexidade ciclomática alta (muitos if/else aninhados)?

**Tratamento de erros:**
- Erros são capturados e tratados ou silenciados?
- Mensagens de erro são úteis para debugging?
- Logs adequados para rastrear problemas em produção?

**Testabilidade:**
- O código é facilmente testável? (injeção de dependência, sem side effects globais)
- Há testes para os comportamentos críticos?
- Cobertura de código adequada?

**Documentação:**
- APIs públicas documentadas?
- Decisões não óbvias comentadas (o "porquê", não o "o quê")?
- README atualizado se houve mudanças de interface pública?

---

## RELATÓRIO CONSOLIDADO

Após analisar todas as perspectivas, apresente:

### Sumário Executivo
| Perspectiva | Status | Itens Críticos |
|-------------|--------|----------------|
| Arquitetura | 🟢/🟡/🔴 | N |
| Segurança   | 🟢/🟡/🔴 | N |
| Performance | 🟢/🟡/🔴 | N |
| Manutenib.  | 🟢/🟡/🔴 | N |

### Prioridades de Ação

**P0 — Bloqueadores (deve corrigir antes do merge):**
1. [arquivo:linha] descrição + solução sugerida

**P1 — Importantes (deve corrigir em breve):**
1. [arquivo:linha] descrição + solução sugerida

**P2 — Melhorias (backlog):**
1. descrição + benefício esperado

### Pontos Positivos
Liste o que está bem feito — é importante reconhecer qualidade.

### Veredicto
- ✅ **Aprovado** — pronto para merge
- ✅ **Aprovado com ressalvas** — merge após P0s corrigidos
- ❌ **Requer revisão** — problemas P0 identificados
