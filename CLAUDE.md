# Claude Code — Mega Skills Pack

Coleção curada dos melhores skills para Claude Code, inspirada nos repositórios mais populares do GitHub:
- [`wshobson/commands`](https://github.com/wshobson/commands) — 57 comandos de produção
- [`levnikolaevich/claude-code-skills`](https://github.com/levnikolaevich/claude-code-skills) — workflow de entrega completo
- [`Jeffallan/claude-skills`](https://github.com/Jeffallan/claude-skills) — 66 skills especializados
- [`alirezarezvani/claude-skills`](https://github.com/alirezarezvani/claude-skills) — 180+ skills

## Workflows (orquestração multi-step)

| Comando | Descrição |
|---------|-----------|
| `/workflows:feature-development` | Desenvolvimento completo de feature: análise → implementação → testes → PR |
| `/workflows:tdd-cycle` | Ciclo TDD completo: RED → GREEN → REFACTOR com gates de qualidade |
| `/workflows:git-workflow` | Workflow Git completo: review → test → commit → PR |
| `/workflows:full-review` | Revisão multi-perspectiva: arquitetura + segurança + performance + UX |
| `/workflows:bug-fix` | Investigação sistemática de bug: reprodução → diagnóstico → fix → validação |

## Tools (utilitários single-purpose)

| Comando | Descrição |
|---------|-----------|
| `/tools:code-review` | Code review detalhado com feedback acionável por categoria |
| `/tools:security-scan` | OWASP Top 10 + análise de dependências vulneráveis + secrets |
| `/tools:debug-trace` | Setup de debugging com logging estruturado e distributed tracing |
| `/tools:deps-upgrade` | Upgrade seguro de dependências com detecção de breaking changes |
| `/tools:test-harness` | Setup de framework de testes (unit, integration, E2E, performance) |
| `/tools:code-explain` | Explicação multi-nível de código com diagramas Mermaid |
| `/tools:architecture` | Análise de arquitetura e sugestões de melhoria com trade-offs |
| `/tools:performance` | Profiling e otimizações de performance com métricas concretas |
| `/tools:refactor` | Refatoração sistemática com quality gates e métricas |
| `/tools:docs-generate` | Geração de documentação (API docs, README, JSDoc, OpenAPI) |
| `/tools:pr-review` | Review de PR com checklist padronizado e feedback estruturado |
| `/tools:issue` | Workflow de resolução de issues GitHub (plan → implement → test → PR) |
| `/tools:api-design` | Assistente de design RESTful/GraphQL com spec OpenAPI |
| `/tools:db-migrate` | Helper de migrações de banco com safety checks e rollback |
| `/tools:optimize-prompt` | Otimização e teste de prompts de IA com análise de qualidade |

## Como usar

```bash
# Exemplos de uso
/workflows:feature-development "adicionar autenticação JWT"
/workflows:bug-fix "erro 500 no endpoint /api/users"
/tools:code-review src/auth/
/tools:security-scan
/tools:deps-upgrade
/tools:api-design "API de pagamentos com Stripe"
```

## Convenções

- **Workflows**: operações complexas que envolvem múltiplas etapas e subagentes
- **Tools**: operações focadas em uma única tarefa bem definida
- Todos os skills usam `claude-sonnet-4-6` por padrão
- `$ARGUMENTS` captura os argumentos passados ao invocar o comando
