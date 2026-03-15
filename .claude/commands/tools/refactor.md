---
model: claude-sonnet-4-6
---

Refatore o código especificado de forma sistemática e segura. Melhore a qualidade sem alterar o comportamento externo. Testes devem passar antes e depois de cada mudança.

**Código a refatorar:** $ARGUMENTS

---

## REGRA FUNDAMENTAL

**O comportamento externo NUNCA muda durante um refactor.** Se não há testes cobrindo o código, escreva-os primeiro (use `/tools:test-harness` ou `/workflows:tdd-cycle`).

---

## Fase 1: PREPARAÇÃO

1. Leia o código a ser refatorado completamente
2. Execute os testes existentes e salve o baseline:
   ```bash
   npm test -- --coverage 2>&1 | tail -30
   # Anote: X tests passing, Y% coverage
   ```

3. Verifique que os testes cobrem o código alvo:
   ```bash
   npm test -- --coverage --collectCoverageFrom="<arquivo>" 2>&1 | grep -A5 "coverage"
   ```

4. Se cobertura < 70%, escreva testes antes de refatorar.

---

## Fase 2: IDENTIFICAÇÃO DE PROBLEMAS

Analise o código e identifique cada categoria de problema:

### 2.1 — Funções/métodos muito longos (> 40 linhas)

```typescript
// Problema: função fazendo múltiplas coisas
async function processOrder(orderId: string, userId: string) {
  // 80 linhas misturando: validação, lógica de negócio, persistência, notificação
}

// Solução: extrair responsabilidades
async function processOrder(orderId: string, userId: string) {
  const order = await this.validateAndGetOrder(orderId, userId);
  const processedOrder = await this.applyOrderProcessing(order);
  await this.persistOrderChanges(processedOrder);
  await this.notifyOrderProcessed(processedOrder);
  return processedOrder;
}
```

### 2.2 — Duplicação de código (DRY)

```bash
# Identificar código duplicado
npx jscpd src/ --min-lines 5 --min-tokens 50 2>/dev/null | head -30
```

```typescript
// Problema: validação duplicada em múltiplos lugares
// controllers/userController.ts:
if (!email || !email.includes('@')) throw new Error('Email inválido');

// controllers/authController.ts:
if (!email || !email.includes('@')) throw new Error('Email inválido');

// Solução: extrair para utilitário compartilhado
// utils/validators.ts
export function validateEmail(email: string): void {
  if (!email || !/^[^@]+@[^@]+\.[^@]+$/.test(email)) {
    throw new ValidationError('Email inválido');
  }
}
```

### 2.3 — Magic numbers e strings

```typescript
// Problema: números e strings sem contexto
if (user.age < 18) throw new Error('underage');
if (status === 3) doSomething();
setTimeout(fn, 86400000);

// Solução: constantes nomeadas
const MINIMUM_AGE = 18;
const DAYS_IN_MS = 24 * 60 * 60 * 1000;

enum OrderStatus {
  PENDING = 1,
  PROCESSING = 2,
  SHIPPED = 3,
  DELIVERED = 4,
}

if (user.age < MINIMUM_AGE) throw new UnderageError();
if (status === OrderStatus.SHIPPED) doSomething();
setTimeout(fn, 1 * DAYS_IN_MS);
```

### 2.4 — Condicionais complexas

```typescript
// Problema: condicionais difíceis de ler
if (user.isActive && user.hasVerifiedEmail && !user.isBanned &&
    (user.role === 'admin' || user.role === 'moderator') &&
    user.lastLoginAt > thirtyDaysAgo) {
  doSomething();
}

// Solução: extrair para função com nome descritivo
function canModerate(user: User): boolean {
  return user.isActive
    && user.hasVerifiedEmail
    && !user.isBanned
    && ['admin', 'moderator'].includes(user.role)
    && user.lastLoginAt > thirtyDaysAgo;
}

if (canModerate(user)) doSomething();
```

### 2.5 — Comentários que compensam código ruim

```typescript
// Problema: comentário explicando código confuso
// Incrementa o contador de tentativas e verifica se excedeu o limite
if (++u.t > 3) block(u);

// Solução: código auto-documentado
user.loginAttempts += 1;
if (user.loginAttempts > MAX_LOGIN_ATTEMPTS) {
  blockUser(user);
}
```

### 2.6 — Classe/módulo com muitas responsabilidades (God Class)

```typescript
// Problema: UserService faz tudo
class UserService {
  createUser() {}
  updateUser() {}
  deleteUser() {}
  sendWelcomeEmail() {}      // responsabilidade de Email
  processPayment() {}        // responsabilidade de Payment
  generateReport() {}        // responsabilidade de Report
  uploadAvatar() {}          // responsabilidade de Storage
}

// Solução: separar responsabilidades
class UserService { createUser() {} updateUser() {} deleteUser() {} }
class UserEmailService { sendWelcomeEmail() {} }
class UserReportService { generateReport() {} }
class UserAvatarService { uploadAvatar() {} }
```

---

## Fase 3: EXECUÇÃO DO REFACTOR

Execute cada refatoração **uma de cada vez**, rodando os testes após cada mudança:

```bash
# Padrão para cada refatoração:
# 1. Fazer a mudança
# 2. Rodar testes
npm test -- --passWithNoTests

# 3. Se passou: commit
git add <arquivos>
git commit -m "refactor: <descrição do que foi refatorado>"

# 4. Se falhou: reverter e investigar
git diff  # ver o que mudou
# corrigir o problema antes de continuar
```

### Técnicas de refatoração segura:

**Extract Function**:
- Selecione o código a extrair
- Identifique variáveis usadas de fora (viram parâmetros)
- Identifique variáveis retornadas (viram retorno)
- Crie a função nova
- Substitua o código original pela chamada

**Rename Variable/Function**:
- Use busca e substituição (mas valide cada ocorrência!)
- Atenção a strings literais com o mesmo nome

**Introduce Parameter Object**:
```typescript
// Antes: muitos parâmetros
function createUser(name: string, email: string, age: number, role: string, isActive: boolean) {}

// Depois: objeto de parâmetros
interface CreateUserParams {
  name: string;
  email: string;
  age: number;
  role: string;
  isActive: boolean;
}
function createUser(params: CreateUserParams) {}
```

---

## Fase 4: MÉTRICAS ANTES VS DEPOIS

Após todas as refatorações, meça a melhoria:

```bash
# Complexidade ciclomática (instalar: npm install -g complexity-report)
cr src/ 2>/dev/null | head -30

# Linhas por arquivo
find src/ -name "*.ts" | xargs wc -l | sort -rn | head -10

# Cobertura final
npm test -- --coverage 2>&1 | tail -20
```

| Métrica | Antes | Depois |
|---------|-------|--------|
| Maior função (linhas) | X | Y |
| Complexidade ciclomática máxima | X | Y |
| Arquivos > 200 linhas | X | Y |
| Duplicação de código | X% | Y% |
| Cobertura de testes | X% | Y% |

---

## Resumo Final

Apresente:
- Lista de refatorações aplicadas com justificativa
- Métricas antes vs depois
- Testes que continuam passando (confirmar: zero regressões)
- Refatorações identificadas mas não aplicadas (e por quê — ex: escopo muito amplo)
- Próximas refatorações sugeridas no backlog
