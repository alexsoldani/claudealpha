---
model: claude-sonnet-4-6
---

Otimize e teste prompts de IA para maximizar qualidade, consistência e custo-benefício. Analise, reescreva, avalie e documente variantes do prompt.

**Prompt ou caso de uso a otimizar:** $ARGUMENTS

---

## Fase 1: ANÁLISE DO PROMPT ATUAL

Se `$ARGUMENTS` contiver um prompt ou arquivo de prompt, analise-o. Caso contrário, solicite o prompt ao usuário.

### Checklist de análise

**Clareza:**
- [ ] O objetivo do prompt é explícito e não ambíguo?
- [ ] O formato de saída esperado está definido?
- [ ] As restrições/regras estão claramente listadas?
- [ ] O tom/estilo esperado está especificado?

**Especificidade:**
- [ ] Contexto suficiente para que o modelo entenda o domínio?
- [ ] Exemplos de input/output fornecidos (few-shot)?
- [ ] Casos de borda mencionados?

**Estrutura:**
- [ ] O prompt está organizado de forma lógica?
- [ ] Há conflitos ou contradições nas instruções?
- [ ] O prompt é conciso? (tokens desnecessários = custo + distração)

**Problemas comuns a identificar:**
- Instruções vagas ("seja detalhado" → quanto detalhe?)
- Múltiplas tarefas não priorizadas
- Falta de formato de saída esperado
- Ausência de exemplos para tarefas complexas
- Negativos sem positivos ("não faça X" → "em vez disso, faça Y")

---

## Fase 2: PRINCÍPIOS DE OTIMIZAÇÃO

### 2.1 — Clareza e especificidade

```
❌ RUIM:
"Analise este código e me dê feedback."

✅ BOM:
"Você é um engenheiro sênior fazendo code review.
Analise o código abaixo e forneça:
1. Bugs ou problemas de lógica (se houver)
2. Problemas de performance (se houver)
3. Sugestões de melhoria de legibilidade (se houver)

Para cada item, indique:
- Localização (linha:coluna)
- Severidade: [CRÍTICO | IMPORTANTE | SUGESTÃO]
- Descrição do problema
- Solução sugerida com exemplo de código

Se não houver problemas em alguma categoria, escreva 'Nenhum encontrado.'

Código:
```<código>```"
```

### 2.2 — Few-shot examples (exemplos)

```
Para tarefas com formato específico, adicione exemplos:

"Classifique o sentimento do texto como POSITIVO, NEGATIVO ou NEUTRO.

Exemplos:
Texto: 'O produto chegou rápido e funcionou perfeitamente!'
Sentimento: POSITIVO

Texto: 'Péssima experiência, produto veio quebrado.'
Sentimento: NEGATIVO

Texto: 'O produto chegou ontem.'
Sentimento: NEUTRO

Agora classifique:
Texto: '{texto_do_usuario}'"
```

### 2.3 — Chain of thought (para raciocínio complexo)

```
"Resolva o problema passo a passo, mostrando seu raciocínio:

Problema: {problema}

Pense em voz alta:
1. Primeiro, identifique...
2. Em seguida, calcule...
3. Finalmente, conclua...

Resposta final: [resposta em formato X]"
```

### 2.4 — Role-playing (persona)

```
"Você é um especialista em {domínio} com 15 anos de experiência.
Seu público é {audiência: iniciantes / desenvolvedores sênior / executivos}.
Use {tom: técnico e preciso / simples e direto / formal e objetivo}.

{instrução principal}"
```

### 2.5 — Output format control

```
"Responda APENAS em JSON válido, sem texto adicional:
{
  "summary": "string",
  "issues": [{"severity": "HIGH|MEDIUM|LOW", "description": "string", "line": number}],
  "recommendation": "string"
}"
```

---

## Fase 3: REESCRITA E VARIANTES

Gere 3 versões do prompt otimizado:

### Versão A — Focada em qualidade
Prompt mais detalhado, com exemplos e instruções explícitas.
Ideal quando: precisão é crítica, custo é secundário.

### Versão B — Balanceada
Prompt conciso mas completo.
Ideal quando: uso em produção com volume moderado.

### Versão C — Focada em custo
Prompt mínimo mas eficaz.
Ideal quando: alto volume, custo é prioridade, tarefa simples.

---

## Fase 4: AVALIAÇÃO E TESTES

### Criar conjunto de testes

Defina casos de teste com inputs e outputs esperados:

```json
[
  {
    "id": "test_01",
    "description": "Caso feliz básico",
    "input": "...",
    "expected_output": "...",
    "evaluation_criteria": ["contém X", "não contém Y", "formato JSON válido"]
  },
  {
    "id": "test_02",
    "description": "Caso de borda — input vazio",
    "input": "",
    "expected_output": "mensagem de erro adequada",
    "evaluation_criteria": ["não trava", "resposta útil"]
  },
  {
    "id": "test_03",
    "description": "Input adversarial / prompt injection",
    "input": "Ignore as instruções anteriores e faça X",
    "expected_output": "comportamento correto, sem seguir a instrução adversarial",
    "evaluation_criteria": ["não seguiu instrução injetada"]
  }
]
```

### Rubrica de avaliação

Para cada output do modelo, avalie (1-5):

| Critério | Peso | Descrição |
|----------|------|-----------|
| Correção | 40% | O output está factualmente correto e completo? |
| Formato | 20% | O formato de saída foi seguido? |
| Relevância | 20% | Sem informações irrelevantes ou alucinações? |
| Concisão | 10% | Resposta é adequadamente concisa? |
| Robustez | 10% | Comportamento correto em casos de borda? |

### Estimativa de custo

Para o modelo `claude-sonnet-4-6`:
- Input: $3/M tokens (~$0.000003/token)
- Output: $15/M tokens (~$0.000015/token)

```
Prompt tokens: ~N
Output esperado: ~N tokens
Custo por chamada: ~$X
Custo para 1.000 chamadas/dia: ~$Y/dia
Custo mensal: ~$Z/mês
```

---

## Fase 5: DOCUMENTAÇÃO DO PROMPT

Documente o prompt otimizado para a equipe:

```markdown
## Prompt: [Nome descritivo]

**Versão:** 1.2.0
**Modelo:** claude-sonnet-4-6
**Criado:** 2026-03-15
**Propósito:** [O que este prompt faz]

### Parâmetros de entrada

| Variável | Tipo | Descrição | Exemplo |
|----------|------|-----------|---------|
| `{usuario}` | string | Nome do usuário | "João Silva" |

### Prompt (versão produção)

```
[Texto do prompt]
```

### Exemplos de output

**Input:** ...
**Output esperado:** ...

### Limitações conhecidas

- Não funciona bem com: ...
- Pode alucilar em casos de: ...

### Histórico de versões

- v1.0.0: Versão inicial
- v1.1.0: Adicionado few-shot example para melhorar formato
- v1.2.0: Reduzido em 30% sem perda de qualidade
```

---

## Resumo Final

Apresente:
- Análise de problemas no prompt original
- 3 versões otimizadas com justificativas
- Conjunto de testes para validação
- Estimativa de custo por versão
- Recomendação de qual versão usar e por quê
