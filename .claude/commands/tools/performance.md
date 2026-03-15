---
model: claude-sonnet-4-6
---

Identifique e corrija gargalos de performance no projeto. Meça antes, otimize, meça depois — sem otimização prematura.

**Área de foco (opcional):** $ARGUMENTS

---

## PRINCÍPIO FUNDAMENTAL

> "Premature optimization is the root of all evil." — Donald Knuth

Sempre meça antes de otimizar. Uma otimização sem dados é um chute. Use `$ARGUMENTS` para focar em uma área específica, ou analise o sistema completo.

---

## Fase 1: PROFILING E MEDIÇÃO

### Node.js

```bash
# Profiling com Node.js nativo
node --prof app.js
node --prof-process isolate-*.log > profile.txt

# Profiling de memória
node --inspect app.js
# Abrir chrome://inspect no Chrome

# Profiling simples em código
console.time('operation-name');
// ... código a medir ...
console.timeEnd('operation-name');
```

```typescript
// Instrumentação com performance API
import { performance, PerformanceObserver } from 'perf_hooks';

async function measureOperation<T>(name: string, fn: () => Promise<T>): Promise<T> {
  const start = performance.now();
  try {
    return await fn();
  } finally {
    const duration = performance.now() - start;
    if (duration > 100) {  // log apenas operações > 100ms
      console.warn(`SLOW: ${name} took ${duration.toFixed(2)}ms`);
    }
  }
}
```

### Python

```bash
# Profiling com cProfile
python -m cProfile -o profile.stats app.py
python -m pstats profile.stats

# Profiling de linha com line_profiler
pip install line-profiler
kernprof -l -v app.py

# Memory profiling
pip install memory-profiler
python -m memory_profiler app.py
```

### Go

```bash
# CPU profiling
go test -cpuprofile=cpu.prof -bench=. ./...
go tool pprof cpu.prof

# Memory profiling
go test -memprofile=mem.prof -bench=. ./...
go tool pprof mem.prof

# Trace
go test -trace=trace.out ./...
go tool trace trace.out
```

---

## Fase 2: ANÁLISE DE BANCO DE DADOS

### Identificar N+1 Queries

```bash
# Habilitar query logging (PostgreSQL)
# Em postgresql.conf:
# log_min_duration_statement = 100  # logar queries > 100ms

# Verificar padrão N+1 no código
grep -rn "\.forEach\|for.*of\|for.*in" src/ --include="*.ts" | \
  grep -A3 "await" | head -30
```

```typescript
// Anti-pattern: N+1 query
const orders = await Order.findAll();
for (const order of orders) {
  order.customer = await Customer.findById(order.customerId); // N queries!
}

// Solução: eager loading / JOIN
const orders = await Order.findAll({
  include: [{ model: Customer }]  // 1 query com JOIN
});

// Solução alternativa: batch loading
const customerIds = orders.map(o => o.customerId);
const customers = await Customer.findAll({
  where: { id: customerIds }  // 1 query com IN clause
});
const customerMap = Object.fromEntries(customers.map(c => [c.id, c]));
orders.forEach(o => o.customer = customerMap[o.customerId]);
```

### Analisar Queries Lentas

```sql
-- PostgreSQL: queries mais lentas
SELECT query, calls, mean_exec_time, total_exec_time
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 20;

-- Verificar índices faltantes
SELECT schemaname, tablename, attname, n_distinct, correlation
FROM pg_stats
WHERE tablename = 'orders'
ORDER BY n_distinct DESC;

-- EXPLAIN ANALYZE para query suspeita
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT * FROM orders WHERE customer_id = 123 AND status = 'pending';
```

```bash
# Criar índice para padrão de query frequente
# ALTER TABLE orders ADD INDEX idx_customer_status (customer_id, status);
```

---

## Fase 3: ANÁLISE DE COMPLEXIDADE ALGORÍTMICA

Procure por algoritmos com complexidade alta onde alternativas eficientes existem:

```typescript
// O(n²) — busca dentro de loop
const result = [];
for (const user of users) {
  for (const order of orders) {
    if (order.userId === user.id) result.push({ user, order }); // O(n²)
  }
}

// O(n) — com Map/HashMap
const ordersByUser = new Map(users.map(u => [u.id, []]));
orders.forEach(o => ordersByUser.get(o.userId)?.push(o));
const result = [...ordersByUser.entries()].map(([userId, orders]) => ({
  user: usersMap.get(userId),
  orders
}));
```

```typescript
// O(n) repetido — busca em array sem cache
function getUser(id: string) {
  return users.find(u => u.id === id); // O(n) a cada chamada!
}

// O(1) — com Map pré-computado
const usersById = new Map(users.map(u => [u.id, u]));
function getUser(id: string) {
  return usersById.get(id); // O(1)
}
```

---

## Fase 4: CACHE

Identifique operações que se beneficiariam de cache:

```typescript
// Padrão: cache-aside com Redis
import { createClient } from 'redis';

const redis = createClient({ url: process.env.REDIS_URL });

async function getUserById(id: string) {
  const cacheKey = `user:${id}`;

  // 1. Tentar cache primeiro
  const cached = await redis.get(cacheKey);
  if (cached) return JSON.parse(cached);

  // 2. Cache miss — buscar no banco
  const user = await userRepository.findById(id);
  if (!user) return null;

  // 3. Armazenar no cache
  await redis.setEx(cacheKey, 3600, JSON.stringify(user)); // TTL: 1 hora

  return user;
}

// Invalidação de cache
async function updateUser(id: string, data: Partial<User>) {
  await userRepository.update(id, data);
  await redis.del(`user:${id}`); // invalidar cache
}
```

### Candidatos ideais para cache:
- Dados de usuário/perfil (muita leitura, pouca escrita)
- Resultados de queries agregadas custosas
- Configurações do sistema
- Contagens/métricas (com TTL curto: 1-5 minutos)
- Resultados de APIs externas

---

## Fase 5: PERFORMANCE DE REDE E I/O

### Paralelizar operações independentes

```typescript
// Sequencial — desnecessariamente lento
const user = await getUser(userId);       // 50ms
const orders = await getOrders(userId);   // 80ms
const addresses = await getAddresses(userId); // 40ms
// Total: ~170ms

// Paralelo — muito mais rápido
const [user, orders, addresses] = await Promise.all([
  getUser(userId),
  getOrders(userId),
  getAddresses(userId),
]); // Total: ~80ms (o mais lento)
```

### Paginação obrigatória

```typescript
// Nunca retornar listas ilimitadas
async function getOrders(userId: string, page = 1, limit = 20) {
  return Order.findAll({
    where: { userId },
    limit,
    offset: (page - 1) * limit,
    order: [['createdAt', 'DESC']],
  });
}
```

### Streaming para dados grandes

```typescript
// Node.js: usar streams para arquivos/exports grandes
import { createReadStream, createWriteStream } from 'fs';
import { pipeline } from 'stream/promises';
import { createGzip } from 'zlib';

app.get('/export', async (req, res) => {
  res.setHeader('Content-Encoding', 'gzip');
  res.setHeader('Content-Type', 'application/json');

  const dbStream = db.query('SELECT * FROM large_table').stream();
  const gzip = createGzip();

  await pipeline(dbStream, gzip, res);
});
```

---

## Fase 6: RELATÓRIO DE PERFORMANCE

### Métricas Antes vs Depois

| Operação | Antes | Depois | Melhoria |
|----------|-------|--------|----------|
| GET /api/users | 850ms | 45ms | 95% |
| Dashboard load | 3.2s | 420ms | 87% |
| Export CSV | OOM | 2.1s | - |

### Problemas Identificados

**[CRÍTICO] N+1 Query em `OrderService.getWithCustomers()`**
- Localização: `src/services/orderService.ts:87`
- Impacto: 1 query por pedido → 500ms para listar 50 pedidos
- Solução: usar JOIN ou DataLoader para batch loading

**[ALTO] Cache ausente para dados de usuário**
- Localização: chamadas repetidas a `userRepository.findById()` por request
- Impacto: 3-5 queries redundantes por request autenticado
- Solução: implementar cache Redis com TTL de 15 minutos

### Próximos Passos

1. Configurar APM (Datadog, New Relic, ou Sentry Performance) para monitoramento contínuo
2. Definir SLOs: ex. p95 < 200ms para endpoints críticos
3. Adicionar testes de performance ao CI/CD para detectar regressões
4. Revisão de índices de banco de dados com DBA
