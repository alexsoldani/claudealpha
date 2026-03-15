---
model: claude-sonnet-4-6
---

Faça um code review detalhado e acionável do código especificado. Seja honesto, construtivo e específico — indique arquivo e linha para cada problema encontrado.

**Alvo da revisão:** $ARGUMENTS

---

## Instrução de Escopo

Se `$ARGUMENTS` especificar um caminho, revise esse arquivo/diretório. Caso contrário, revise as mudanças staged/unstaged:
```bash
git diff HEAD --name-only 2>/dev/null
```

Leia o(s) arquivo(s) completo(s) antes de iniciar a revisão.

---

## 1. CORREÇÃO E LÓGICA

Verifique a correção do código:

- **Bugs óbvios**: off-by-one errors, condições invertidas, operadores errados
- **Condições de borda**: null/undefined, arrays vazios, strings vazias, números negativos ou zero
- **Lógica incorreta**: o algoritmo implementado faz o que a especificação exige?
- **Race conditions**: variáveis compartilhadas sem sincronização adequada
- **Error handling**: erros silenciados, `catch(e) {}` vazio, exceções não tratadas

Formato de feedback:
```
[CRÍTICO] auth/login.js:47 — A comparação usa `==` em vez de `===`, permitindo bypass de autenticação com coerção de tipos.
Sugestão: `if (inputPassword === storedHash)`
```

---

## 2. SEGURANÇA

Verifique vulnerabilidades de segurança:

- **Injection**: SQL, command, LDAP — inputs do usuário sem sanitização
- **XSS**: dados externos renderizados como HTML sem escape
- **Secrets**: API keys, senhas, tokens hardcoded
- **Autorização**: operações sensíveis sem verificação de permissão
- **Dados sensíveis em logs**: senhas, tokens, PII em mensagens de log
- **Path traversal**: caminhos de arquivo construídos com input do usuário

---

## 3. PERFORMANCE

Identifique problemas de performance:

- **N+1 queries**: busca de dados em loop
- **Complexidade algorítmica**: O(n²) onde O(n log n) ou O(n) seria possível
- **Objetos grandes em memória**: datasets completos que deveriam ser paginados/streamados
- **Operações síncronas bloqueantes**: I/O sem async/await
- **Cálculos repetidos**: mesma computação custosa dentro de loop

---

## 4. MANUTENIBILIDADE

Avalie a qualidade do código para o time:

- **Nomes**: variáveis, funções e classes com nomes que descrevem claramente a intenção
  - Evitar: `data`, `info`, `tmp`, `x`, `result` sem contexto
  - Preferir: `userEmailList`, `calculateOrderTotal`, `AuthorizationError`
- **Funções longas**: funções > 40-50 linhas geralmente fazem mais de uma coisa
- **Comentários**: explicam o "porquê" quando a lógica não é óbvia? Comentários que explicam o "o quê" são redundantes
- **Magic numbers/strings**: literais sem contexto (`if (status === 3)` vs `if (status === OrderStatus.CANCELLED)`)
- **Duplicação**: código idêntico ou muito similar em múltiplos lugares

---

## 5. DESIGN E ARQUITETURA

Avalie as decisões de design:

- **SRP**: cada função/classe tem uma única responsabilidade?
- **Acoplamento**: componentes dependem de abstrações ou de implementações concretas?
- **Testabilidade**: o código pode ser testado em isolamento? (injeção de dependência, sem globals)
- **Consistência**: segue os padrões estabelecidos no restante do projeto?

---

## RELATÓRIO DE REVISÃO

Organize o feedback em prioridades:

### Bloqueadores (deve corrigir antes do merge)
> Problemas de segurança, bugs críticos, erros que causarão falhas em produção

| # | Arquivo:Linha | Problema | Sugestão |
|---|---------------|----------|----------|
| 1 | `auth/login.js:47` | Descrição | Solução |

### Importantes (deve corrigir em breve)
> Problemas de qualidade, performance, ou manutenibilidade significativos

| # | Arquivo:Linha | Problema | Sugestão |
|---|---------------|----------|----------|

### Sugestões (opcional, mas recomendado)
> Melhorias de legibilidade, refatorações pequenas, convenções

| # | Arquivo:Linha | Sugestão |
|---|---------------|----------|

### Pontos Positivos
> O que está bem feito (sempre importante mencionar)

---

## VEREDICTO

- ✅ **Aprovado** — código de qualidade, pronto para merge
- ✅ **Aprovado com sugestões** — minor issues que podem ser endereçados depois
- 🔄 **Solicitar mudanças** — issues importantes que devem ser corrigidos
- ❌ **Rejeitar** — problemas críticos que bloqueiam o merge

**Justificativa:** [2-3 frases explicando o veredicto]
