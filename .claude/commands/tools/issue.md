---
model: claude-sonnet-4-6
---

Resolva um issue do GitHub de forma completa: análise, implementação, testes e PR. Siga o fluxo de entrega completo com qualidade de produção.

**Número ou descrição do issue:** $ARGUMENTS

---

## Fase 1: ENTENDIMENTO DO ISSUE

```bash
# Se número de issue fornecido, buscar detalhes
ISSUE="${ARGUMENTS:-}"

if echo "$ISSUE" | grep -qE '^[0-9]+$'; then
  gh issue view $ISSUE
  echo "=== Comentários do issue ==="
  gh issue view $ISSUE --comments
else
  echo "Buscando issues relacionados..."
  gh issue list --search "$ISSUE" --limit 5
fi
```

Analise o issue e identifique:

1. **Tipo**: bug, feature, improvement, documentation, security
2. **Prioridade/urgência** indicada (labels, milestone)
3. **Critérios de aceite** — quando o issue estará resolvido?
4. **Stakeholders** — quem abriu, quem está assignado, quem comentou?
5. **Contexto adicional** — links, screenshots, logs de erro

Se algum critério de aceite não estiver claro, **adicione um comentário** pedindo esclarecimentos:
```bash
gh issue comment $ISSUE --body "Antes de começar a implementação, tenho algumas perguntas:
1. [pergunta específica]
2. [outra pergunta]

Isso garantirá que a solução atenda exatamente ao esperado."
```

---

## Fase 2: INVESTIGAÇÃO TÉCNICA

Explore o código relevante:

```bash
# Buscar código relacionado ao issue
KEYWORDS=$(echo "$ISSUE" | tr ' ' '\n' | grep -v '^[0-9]$' | head -5)
for kw in $KEYWORDS; do
  grep -rn "$kw" src/ --include="*.{ts,js,py,go}" -l 2>/dev/null | head -5
done
```

Leia os arquivos relevantes para entender:
- Como o sistema atual funciona na área do issue
- Quais arquivos precisarão ser modificados
- Dependências e efeitos colaterais potenciais

Elabore um plano de implementação antes de escrever código:
1. Lista de arquivos a criar/modificar
2. Mudanças necessárias em cada arquivo
3. Novos testes necessários
4. Riscos/complexidades identificados

---

## Fase 3: CRIAR BRANCH

```bash
# Nomear branch com referência ao issue
ISSUE_NUM=$(echo "$ARGUMENTS" | grep -oE '^[0-9]+' || echo "")
ISSUE_TITLE=$(gh issue view ${ISSUE_NUM} --json title -q '.title' 2>/dev/null | \
  tr '[:upper:]' '[:lower:]' | \
  sed 's/[^a-z0-9]/-/g' | \
  sed 's/--*/-/g' | \
  cut -c1-40)

BRANCH_NAME="fix/${ISSUE_NUM}-${ISSUE_TITLE}"
# ou: "feat/${ISSUE_NUM}-${ISSUE_TITLE}"

git checkout -b $BRANCH_NAME
echo "Branch criada: $BRANCH_NAME"
```

---

## Fase 4: IMPLEMENTAÇÃO

Execute a implementação seguindo o plano:

1. **Para bugs**: escreva primeiro um teste que reproduz o bug (TDD — use `/workflows:tdd-cycle`)
2. **Para features**: implemente incrementalmente, testando a cada etapa
3. **Para melhorias**: faça mudanças mínimas e focadas

Regras:
- Código production-ready desde o início (não "funciona mas está sujo")
- Trate erros explicitamente
- Siga os padrões de código do projeto
- Não refatore código não relacionado ao issue

Commits atômicos e descritivos:
```bash
git add <arquivos específicos>
git commit -m "fix(#${ISSUE_NUM}): <descrição da mudança>"
```

---

## Fase 5: TESTES

```bash
# Rodar todos os testes
if [ -f package.json ]; then
  npm test -- --passWithNoTests --coverage
elif [ -f pyproject.toml ] || [ -f setup.py ]; then
  pytest -v --cov=.
elif [ -f go.mod ]; then
  go test ./... -race
fi
```

**Critérios:**
- [ ] Todos os testes pré-existentes continuam passando
- [ ] Novo teste que falha sem a correção, passa com ela
- [ ] Cobertura de código não diminuiu

---

## Fase 6: SELF-REVIEW

Antes de criar o PR:

```bash
# Ver tudo que será commitado
git diff origin/main...HEAD
```

Checklist:
- [ ] O código resolve o issue descrito?
- [ ] Nenhum `console.log`, `debugger`, ou `TODO` crítico esquecido
- [ ] Nenhuma credencial ou secret hardcoded
- [ ] Lint sem erros
- [ ] Build sem erros (se aplicável)
- [ ] Documentação atualizada (se necessário)

---

## Fase 7: PULL REQUEST

```bash
git push -u origin $BRANCH_NAME

# Criar PR linkando ao issue
gh pr create \
  --title "$(gh issue view ${ISSUE_NUM:-} --json title -q '.title' 2>/dev/null || echo "$ARGUMENTS")" \
  --body "$(cat <<EOF
## Resolução

Closes #${ISSUE_NUM:-}

## O que foi mudado

- [Mudança principal]
- [Mudança secundária]

## Como testar

1. [Passo para reproduzir o cenário do issue]
2. [Verificar que o comportamento esperado ocorre]
3. [Verificar que cenários adjacentes não foram afetados]

## Checklist

- [x] Testes passando
- [x] Lint sem erros
- [x] Issue resolvido conforme critérios de aceite
- [ ] Documentação atualizada (se aplicável)
- [ ] Breaking changes documentados (se aplicável)
EOF
)"
```

---

## Fase 8: COMUNICAÇÃO

Atualize o issue com o progresso:

```bash
# Comentar no issue sobre o PR criado
PR_URL=$(gh pr view --json url -q '.url')
gh issue comment ${ISSUE_NUM:-} --body "PR criado para resolver este issue: $PR_URL

**Mudanças implementadas:**
- [Resumo da implementação]

**Como testar:**
[Instruções de teste]"
```

---

## Resumo Final

Apresente:
- Link do PR criado
- Descrição das mudanças implementadas
- Testes adicionados
- Qualquer decisão de design que precise ser discutida no PR
