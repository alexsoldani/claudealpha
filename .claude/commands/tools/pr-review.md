---
model: claude-sonnet-4-6
---

Faça uma revisão completa de um Pull Request, analisando código, testes, descrição e impacto. Forneça feedback construtivo e um veredicto claro.

**Número do PR ou branch (opcional):** $ARGUMENTS

---

## Fase 1: COLETAR INFORMAÇÕES DO PR

```bash
# Se número do PR fornecido
PR_NUMBER="${ARGUMENTS:-}"

if [ -n "$PR_NUMBER" ]; then
  # Buscar informações do PR via gh CLI
  gh pr view $PR_NUMBER
  echo "=== Arquivos modificados ==="
  gh pr diff $PR_NUMBER --name-only
  echo "=== Diff completo ==="
  gh pr diff $PR_NUMBER
else
  # Revisar branch atual vs main
  BASE_BRANCH=$(git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's|refs/remotes/origin/||' || echo "main")
  echo "=== Commits neste PR ==="
  git log --oneline $BASE_BRANCH..HEAD
  echo "=== Arquivos modificados ==="
  git diff --name-only $BASE_BRANCH..HEAD
  echo "=== Diff ==="
  git diff $BASE_BRANCH..HEAD
fi
```

Leia os arquivos modificados em sua totalidade para entender o contexto.

---

## Fase 2: ANÁLISE DA DESCRIÇÃO DO PR

Avalie a qualidade da descrição:

**Checklist da descrição:**
- [ ] Título é claro e descreve a mudança (não "fix bug" — "fix: null pointer exception when user has no address")
- [ ] Descreve O QUE foi mudado
- [ ] Descreve POR QUE foi mudado (motivação/contexto)
- [ ] Inclui instruções de como testar
- [ ] Referencia issues relacionados (Closes #X)
- [ ] Screenshots para mudanças de UI
- [ ] Breaking changes documentados

Se a descrição for inadequada, sugira melhorias específicas.

---

## Fase 3: ANÁLISE DO CÓDIGO

### 3.1 Correção e Lógica

- O código faz o que a descrição/issue diz?
- Há bugs ou casos de borda não tratados?
- Condições de erro são tratadas adequadamente?
- Validações de input estão presentes onde necessário?

### 3.2 Segurança

- Novos endpoints têm autenticação/autorização?
- Inputs do usuário são sanitizados?
- Nenhum secret hardcoded introduzido?
- Consultas ao banco usam parametrização?

```bash
# Verificar secrets no diff
git diff $BASE_BRANCH..HEAD | grep -E "^\+" | \
  grep -iE "(password|secret|api_key|token)\s*=\s*['\"][^'\"]{8,}" | \
  grep -v -E "(test|mock|example|env\.|process\.env)"
```

### 3.3 Testes

```bash
# Verificar se há testes nas mudanças
git diff --name-only $BASE_BRANCH..HEAD | grep -E "test|spec" | head -10

# Proporção de código de prod vs test
PROD_LINES=$(git diff --stat $BASE_BRANCH..HEAD | grep -v "test\|spec" | grep "+\|-" | tail -1)
TEST_LINES=$(git diff --stat $BASE_BRANCH..HEAD | grep -E "test|spec" | tail -5)
echo "Prod: $PROD_LINES"
echo "Test: $TEST_LINES"
```

Perguntas a responder:
- Há testes para as novas funcionalidades?
- Os testes cobrem os casos de borda?
- Os testes são realmente úteis (não apenas para coverage)?
- Há testes de regressão para bugs corrigidos?

### 3.4 Performance

- Novos endpoints têm paginação para listagens?
- Novos queries ao banco têm índices adequados?
- Operações assíncronas independentes são paralelas?
- Há chamadas N+1 introduzidas?

### 3.5 Manutenibilidade

- Nomes de variáveis/funções são descritivos?
- Funções são focadas (uma responsabilidade)?
- Duplicação evitada?
- Código segue padrões do projeto?

---

## Fase 4: ANÁLISE DE IMPACTO

### Breaking Changes

Identifique mudanças que quebram compatibilidade:
- Endpoints removidos ou com assinatura alterada?
- Campos obrigatórios adicionados a responses existentes?
- Mudanças no esquema do banco sem migration adequada?
- Variáveis de ambiente novas sem valor padrão?

### Escopo das Mudanças

```bash
# Tamanho do PR
git diff --stat $BASE_BRANCH..HEAD | tail -1
# Ideal: < 400 linhas. PRs grandes são difíceis de revisar bem.
```

Se o PR for muito grande (> 500 linhas), sugira como poderia ser dividido.

### Dependências Novas

```bash
# Verificar novas dependências adicionadas
git diff $BASE_BRANCH..HEAD -- package.json | grep "^\+" | grep -v "^+++"
```

Para cada nova dependência: justificativa, maturidade do pacote, tamanho no bundle?

---

## RELATÓRIO DE REVISÃO

### Sumário

| Categoria | Status | Comentários |
|-----------|--------|-------------|
| Funcionalidade | ✅/⚠️/❌ | ... |
| Testes | ✅/⚠️/❌ | ... |
| Segurança | ✅/⚠️/❌ | ... |
| Performance | ✅/⚠️/❌ | ... |
| Código | ✅/⚠️/❌ | ... |
| Documentação | ✅/⚠️/❌ | ... |

### Comentários Específicos

Para cada problema encontrado, use o formato:

**[BLOQUEADOR]** `path/to/file.ts:42`
> Problema: SQL query vulnerável a injection — `query("SELECT * FROM users WHERE id=" + req.params.id)`
> Sugestão: `query("SELECT * FROM users WHERE id = ?", [req.params.id])`

**[IMPORTANTE]** `path/to/file.ts:87`
> Falta tratamento de erro quando `fetchUser()` retorna null — causa crash no endpoint.

**[SUGESTÃO]** `path/to/file.ts:103`
> Nomes de variáveis `d`, `r`, `tmp` são difíceis de entender. Sugestão: `orderData`, `response`, `tempBuffer`.

**[ELOGIO]** `path/to/service.ts`
> Boa separação de responsabilidades. A extração de `EmailNotificationService` deixou o código muito mais limpo.

---

### Veredicto

**✅ APROVADO**
> O PR está em boa forma. [1-2 frases de justificativa]

**✅ APROVADO COM RESSALVAS**
> Aprovado, mas recomendo endereçar os comentários de [categoria] antes do merge.

**🔄 SOLICITAR MUDANÇAS**
> Requer correções antes do merge. Principais pontos: [listar 2-3 mais importantes]

**❌ REJEITAR**
> Fundamentalmente problemático. [razão principal]. Sugestão: [abordagem alternativa]

---

### Próximos Passos

1. [Ação específica para o autor do PR]
2. [Outra ação]
3. Após correções, solicitar nova revisão em: [área específica]
