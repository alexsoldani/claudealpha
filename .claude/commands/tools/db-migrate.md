---
model: claude-sonnet-4-6
---

Gerencie migrações de banco de dados com segurança: crie migrações, verifique reversibilidade, valide em staging antes de produção, e implemente com zero downtime.

**Operação ou mudança de schema (opcional):** $ARGUMENTS

---

## Fase 1: ANÁLISE DO AMBIENTE

```bash
# Identificar ORM/migration tool
ls -la migrations/ db/migrate/ alembic/ 2>/dev/null
cat package.json 2>/dev/null | grep -E "knex|sequelize|typeorm|prisma|drizzle" | head -5
cat pyproject.toml requirements.txt 2>/dev/null | grep -E "alembic|django|sqlalchemy" | head -5

# Estado atual das migrações
if command -v npx knex 2>/dev/null; then
  npx knex migrate:status 2>/dev/null
elif [ -f prisma/schema.prisma ]; then
  npx prisma migrate status 2>/dev/null
elif command -v alembic 2>/dev/null; then
  alembic current 2>/dev/null
fi
```

---

## Fase 2: CRIAR MIGRAÇÃO

### Prisma (Node.js)

```bash
# Modificar schema.prisma primeiro, depois gerar migration
npx prisma migrate dev --name "add_payment_method_to_orders"

# Verificar o SQL gerado
cat prisma/migrations/*/migration.sql
```

### Knex (Node.js)

```bash
npx knex migrate:make add_payment_method_to_orders --knexfile knexfile.ts
```

```typescript
// migrations/20260315_add_payment_method_to_orders.ts
import type { Knex } from 'knex';

export async function up(knex: Knex): Promise<void> {
  await knex.schema.table('orders', (table) => {
    // Adicionar coluna com valor padrão para não quebrar dados existentes
    table.string('payment_method', 50).notNullable().defaultTo('credit_card')
      .comment('Método de pagamento: credit_card, pix, boleto');

    // Índice para queries frequentes por payment_method
    table.index('payment_method', 'idx_orders_payment_method');
  });
}

export async function down(knex: Knex): Promise<void> {
  await knex.schema.table('orders', (table) => {
    table.dropIndex('payment_method', 'idx_orders_payment_method');
    table.dropColumn('payment_method');
  });
}
```

### Alembic (Python)

```bash
alembic revision --autogenerate -m "add_payment_method_to_orders"
```

```python
# alembic/versions/abc123_add_payment_method_to_orders.py
from alembic import op
import sqlalchemy as sa

revision = 'abc123'
down_revision = 'previous_revision_id'

def upgrade() -> None:
    op.add_column('orders',
        sa.Column('payment_method', sa.String(50), nullable=False,
                  server_default='credit_card')
    )
    op.create_index('idx_orders_payment_method', 'orders', ['payment_method'])

def downgrade() -> None:
    op.drop_index('idx_orders_payment_method', 'orders')
    op.drop_column('orders', 'payment_method')
```

---

## Fase 3: CHECKLIST DE SEGURANÇA

Antes de executar qualquer migração em produção, verifique:

### 3.1 — A migração é reversível?

Todo `up()` deve ter um `down()` correspondente que reverte a mudança.

❌ **Mudanças irreversíveis** (requerem cuidado extra):
- `DROP TABLE` / `DROP COLUMN` — dados são perdidos permanentemente
- `ALTER COLUMN` para NOT NULL em colunas existentes — falha se há NULLs
- Remover enum values — dados existentes com o valor removido ficam inválidos

✅ **Migrações seguras**:
- Adicionar coluna com valor padrão
- Criar índice
- Adicionar tabela nova
- Adicionar enum value

### 3.2 — Zero Downtime Migration

Para tabelas com alto volume, use o padrão expand-contract:

```sql
-- FASE 1: EXPAND (deploy com código que suporta ambos os estados)
ALTER TABLE users ADD COLUMN full_name VARCHAR(255);
-- Código escreve em first_name + last_name E full_name simultaneamente

-- FASE 2: BACKFILL (preencher dados existentes em batches)
-- NUNCA fazer UPDATE em toda a tabela de uma vez em produção!
UPDATE users SET full_name = first_name || ' ' || last_name
WHERE full_name IS NULL
  AND id BETWEEN 1 AND 10000;
-- Repetir em batches de 10.000 com pequenas pausas

-- FASE 3: CONTRACT (após validar que todos os dados foram migrados)
ALTER TABLE users ALTER COLUMN full_name SET NOT NULL;
-- Deploy do código que usa apenas full_name

-- FASE 4: CLEANUP (semanas depois, quando safe)
ALTER TABLE users DROP COLUMN first_name;
ALTER TABLE users DROP COLUMN last_name;
```

### 3.3 — Índices em Produção

```sql
-- ERRADO: bloqueia a tabela inteira durante criação
CREATE INDEX idx_users_email ON users(email);

-- CORRETO: non-blocking no PostgreSQL
CREATE INDEX CONCURRENTLY idx_users_email ON users(email);

-- Em Knex:
await knex.raw('CREATE INDEX CONCURRENTLY idx_users_email ON users(email)');
```

### 3.4 — Mudanças NOT NULL

```sql
-- ERRADO: falha se há NULLs existentes
ALTER TABLE orders ALTER COLUMN payment_method SET NOT NULL;

-- CORRETO: passo a passo
-- 1. Adicionar coluna nullable
ALTER TABLE orders ADD COLUMN payment_method VARCHAR(50);

-- 2. Backfill (em batches)
UPDATE orders SET payment_method = 'credit_card' WHERE payment_method IS NULL;

-- 3. Adicionar constraint NOT NULL com default
ALTER TABLE orders ALTER COLUMN payment_method SET NOT NULL;
ALTER TABLE orders ALTER COLUMN payment_method SET DEFAULT 'credit_card';
```

---

## Fase 4: TESTAR ANTES DE PRODUÇÃO

```bash
# 1. Rodar em banco de desenvolvimento
if [ -f package.json ]; then
  DATABASE_URL=$DEV_DATABASE_URL npx knex migrate:latest
  # ou: DATABASE_URL=$DEV_DATABASE_URL npx prisma migrate deploy
elif command -v alembic 2>/dev/null; then
  DATABASE_URL=$DEV_DATABASE_URL alembic upgrade head
fi

# 2. Verificar estado
npx knex migrate:status 2>/dev/null

# 3. Testar rollback
npx knex migrate:rollback 2>/dev/null
# ou: alembic downgrade -1

# 4. Reaplicar (confirmar idempotência)
npx knex migrate:latest 2>/dev/null

# 5. Rodar testes de integração
npm run test:integration 2>/dev/null
```

---

## Fase 5: PLANO DE ROLLBACK

Antes de aplicar em produção, tenha um plano de rollback documentado:

```markdown
## Plano de Rollback — Migration: add_payment_method_to_orders

**Tempo estimado de rollback:** 2 minutos

**Passo 1:** Reverter o deploy da aplicação para a versão anterior
\`\`\`bash
kubectl rollout undo deployment/api
# ou: heroku rollback
\`\`\`

**Passo 2:** Executar rollback da migration
\`\`\`bash
DATABASE_URL=$PROD_DATABASE_URL npx knex migrate:rollback
\`\`\`

**Passo 3:** Verificar que a aplicação está funcionando
\`\`\`bash
curl https://api.example.com/health
\`\`\`

**Riscos:** Nenhum dado é perdido pois apenas adicionamos uma coluna com default.
```

---

## Resumo Final

Apresente:
- Arquivo(s) de migração criados
- SQL gerado (para revisão)
- Checklist de segurança preenchido
- Plano de rollback documentado
- Comandos para executar em cada ambiente
- Estimativa de tempo e impacto (lock time) em tabelas grandes
