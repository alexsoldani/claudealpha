---
model: claude-sonnet-4-6
---

Analise a arquitetura do projeto, identifique padrões, pontos fracos e oportunidades de melhoria. Forneça recomendações concretas com trade-offs claros.

**Foco da análise (opcional):** $ARGUMENTS

---

## Fase 1: MAPEAMENTO DA ARQUITETURA ATUAL

```bash
# Estrutura de alto nível
find . -maxdepth 3 -type d | grep -v -E "node_modules|\.git|\.next|dist|build|__pycache__|\.pytest_cache" | sort

# Identificar camadas e módulos
ls -la src/ 2>/dev/null || ls -la app/ 2>/dev/null || ls -la pkg/ 2>/dev/null

# Dependências externas
cat package.json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); deps = {**d.get('dependencies',{}), **d.get('devDependencies',{})}; [print(k,v) for k,v in sorted(deps.items())]" 2>/dev/null
```

Leia os arquivos principais para entender a estrutura:
- Entry points (main.ts, index.js, app.py, main.go)
- Configurações (app config, database config, DI container)
- Módulos principais

---

## Fase 2: IDENTIFICAÇÃO DO PADRÃO ARQUITETURAL

Identifique qual padrão a aplicação segue (ou tenta seguir):

### Padrões comuns a identificar:

**MVC (Model-View-Controller)**
```
src/
  models/       ← Model
  views/        ← View
  controllers/  ← Controller
```

**Clean Architecture / Hexagonal**
```
src/
  domain/          ← Entities, Value Objects, Domain Services
  application/     ← Use Cases, Application Services
  infrastructure/  ← Repositories impl, External services
  presentation/    ← Controllers, CLI, GraphQL resolvers
```

**Modular / Feature-based**
```
src/
  modules/
    users/    ← tudo relacionado a usuários
    orders/   ← tudo relacionado a pedidos
    payments/ ← tudo relacionado a pagamentos
```

**Microservices**
```
services/
  user-service/
  order-service/
  notification-service/
```

Descreva o padrão encontrado e avalie o quão bem está sendo seguido (1-10).

---

## Fase 3: ANÁLISE DE DEPENDÊNCIAS

### Mapa de dependências entre módulos

Identifique quais módulos dependem de quais:

```mermaid
graph TD
    A[Controllers] --> B[Services]
    B --> C[Repositories]
    B --> D[External APIs]
    C --> E[(Database)]
    B --> F[Cache]
```

### Problemas de acoplamento

Verifique:
- **Dependências circulares**: módulo A depende de B que depende de A
- **Violação de camadas**: controller acessando repositório diretamente
- **God classes**: classes com muitas responsabilidades e muitos dependentes
- **Imports cruzados entre features**: `orders/` importando de `users/` sem interface clara

```bash
# Detectar imports cruzados suspeitos (Node.js)
grep -rn "from '.*'" src/ --include="*.ts" | \
  grep -v "node_modules\|test\|spec" | \
  awk -F"'" '{print $2}' | \
  sort | uniq -c | sort -rn | head -20
```

---

## Fase 4: AVALIAÇÃO POR ATRIBUTOS DE QUALIDADE

### 4.1 Manutenibilidade

| Critério | Avaliação | Observação |
|----------|-----------|------------|
| Separação de responsabilidades | 🟢/🟡/🔴 | ... |
| Consistência de padrões | 🟢/🟡/🔴 | ... |
| Facilidade para encontrar código | 🟢/🟡/🔴 | ... |
| Tamanho de classes/funções | 🟢/🟡/🔴 | ... |

### 4.2 Testabilidade

- Dependências são injetadas (DI) ou instanciadas diretamente?
- Lógica de negócio separada de I/O (banco, HTTP)?
- Efeitos colaterais isolados?

### 4.3 Escalabilidade

- Stateless? (pode escalar horizontalmente com múltiplas instâncias?)
- Operações pesadas em background workers ou inline na request?
- Cache em operações repetidas e custosas?
- Banco de dados com índices adequados para os padrões de query?

### 4.4 Resiliência

- Circuit breakers para serviços externos?
- Retry com exponential backoff?
- Timeouts configurados?
- Graceful shutdown implementado?

---

## Fase 5: IDENTIFICAÇÃO DE ANTI-PATTERNS

Procure ativamente por anti-patterns comuns:

**Big Ball of Mud**: ausência de estrutura, tudo acoplado a tudo
```bash
# Arquivos muito grandes (> 300 linhas geralmente é sinal)
find src/ -name "*.ts" -o -name "*.py" 2>/dev/null | xargs wc -l 2>/dev/null | sort -rn | head -10
```

**Anemic Domain Model**: entidades sem comportamento, lógica espalhada nos services
```typescript
// Anti-pattern: Order sem comportamento
class Order { id: string; status: string; items: Item[]; }
// Lógica em OrderService.calculateTotal(), OrderService.cancel(), etc.

// Melhor: Order com comportamento
class Order {
  calculateTotal(): Money { ... }
  cancel(): void { ... }
  addItem(item: Item): void { ... }
}
```

**Repository doing too much**: repositórios com lógica de negócio
**Service locator**: uso de `container.get()` em vez de injeção de dependência explícita
**Shared mutable state**: variáveis globais ou singletons mutáveis

---

## Fase 6: RECOMENDAÇÕES

### Prioridade Alta (P0 — impacto imediato)

Para cada recomendação, forneça:

```
### Recomendação: [título]
**Problema atual**: descrição do que está errado
**Impacto**: como afeta manutenibilidade/performance/segurança
**Solução proposta**: o que fazer
**Esforço estimado**: baixo/médio/alto
**Como implementar**:
  1. Passo 1
  2. Passo 2
**Antes vs Depois**:
  // Antes:
  // código atual problemático

  // Depois:
  // código melhorado
```

### Prioridade Média (P1 — melhorias importantes)
...

### Backlog (P2 — melhorias de longo prazo)
...

---

## DIAGRAMA DE ARQUITETURA PROPOSTA

Se houver melhorias significativas, mostre a arquitetura alvo:

```mermaid
graph TB
    subgraph Presentation
        API[REST API]
        GQL[GraphQL]
    end

    subgraph Application
        UC[Use Cases]
    end

    subgraph Domain
        E[Entities]
        DS[Domain Services]
        R[Repository Interfaces]
    end

    subgraph Infrastructure
        DB[(PostgreSQL)]
        Cache[(Redis)]
        MQ[Message Queue]
        RI[Repository Impl]
    end

    API --> UC
    GQL --> UC
    UC --> E
    UC --> DS
    UC --> R
    R -.implements.-> RI
    RI --> DB
    RI --> Cache
    DS --> MQ
```

---

## Resumo Executivo

| Aspecto | Score Atual | Score Alvo | Esforço |
|---------|-------------|------------|---------|
| Separação de camadas | 6/10 | 8/10 | Médio |
| Testabilidade | 4/10 | 8/10 | Alto |
| Manutenibilidade | 7/10 | 9/10 | Baixo |
| Resiliência | 5/10 | 8/10 | Médio |

**Principal recomendação**: [1 frase descrevendo a mudança mais importante]

**Caminho de migração sugerido**: como evoluir de forma incremental sem reescritas grandes
