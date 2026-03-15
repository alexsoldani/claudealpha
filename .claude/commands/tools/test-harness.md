---
model: claude-sonnet-4-6
---

Configure um framework de testes completo para o projeto, cobrindo unit tests, integration tests, E2E tests e testes de performance. Adapte ao stack tecnológico identificado.

**Componente ou tipo de teste específico (opcional):** $ARGUMENTS

---

## Fase 1: ANÁLISE DO PROJETO

```bash
# Detectar stack e testes existentes
ls package.json pyproject.toml go.mod Cargo.toml 2>/dev/null
ls -la test/ tests/ spec/ __tests__/ e2e/ 2>/dev/null
cat package.json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(json.dumps(d.get('scripts',{}), indent=2))" 2>/dev/null
```

---

## Fase 2: UNIT TESTS

### Node.js / TypeScript — Jest + Testing Library

```bash
npm install -D jest @types/jest ts-jest \
  @testing-library/react @testing-library/jest-dom @testing-library/user-event
```

```javascript
// jest.config.ts
import type { Config } from 'jest';

const config: Config = {
  preset: 'ts-jest',
  testEnvironment: 'node',
  roots: ['<rootDir>/src'],
  testMatch: ['**/__tests__/**/*.ts', '**/*.test.ts', '**/*.spec.ts'],
  collectCoverageFrom: [
    'src/**/*.{ts,tsx}',
    '!src/**/*.d.ts',
    '!src/**/index.ts',
    '!src/**/*.stories.tsx',
  ],
  coverageThresholds: {
    global: {
      branches: 70,
      functions: 80,
      lines: 80,
      statements: 80,
    },
  },
  moduleNameMapper: {
    '^@/(.*)$': '<rootDir>/src/$1',
  },
  setupFilesAfterFramework: ['<rootDir>/jest.setup.ts'],
};
export default config;
```

```typescript
// Exemplo de unit test bem estruturado
// src/services/__tests__/userService.test.ts
import { UserService } from '../userService';
import { UserRepository } from '../../repositories/userRepository';

// Mock do repositório
jest.mock('../../repositories/userRepository');

describe('UserService', () => {
  let userService: UserService;
  let mockRepo: jest.Mocked<UserRepository>;

  beforeEach(() => {
    mockRepo = new UserRepository() as jest.Mocked<UserRepository>;
    userService = new UserService(mockRepo);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('createUser', () => {
    it('deve criar usuário com dados válidos', async () => {
      // Arrange
      const userData = { email: 'user@test.com', name: 'Test User' };
      const expectedUser = { id: '123', ...userData, createdAt: new Date() };
      mockRepo.save.mockResolvedValue(expectedUser);

      // Act
      const result = await userService.createUser(userData);

      // Assert
      expect(result).toEqual(expectedUser);
      expect(mockRepo.save).toHaveBeenCalledWith(expect.objectContaining(userData));
    });

    it('deve lançar erro para email inválido', async () => {
      await expect(
        userService.createUser({ email: 'not-an-email', name: 'Test' })
      ).rejects.toThrow('Email inválido');
      expect(mockRepo.save).not.toHaveBeenCalled();
    });
  });
});
```

### Python — pytest

```bash
pip install pytest pytest-cov pytest-asyncio pytest-mock factory-boy
```

```python
# pytest.ini / pyproject.toml
[tool.pytest.ini_options]
testpaths = ["tests"]
python_files = ["test_*.py", "*_test.py"]
python_classes = ["Test*"]
python_functions = ["test_*"]
asyncio_mode = "auto"
addopts = "-v --cov=src --cov-report=term-missing --cov-fail-under=80"

# conftest.py
import pytest
from unittest.mock import AsyncMock, MagicMock

@pytest.fixture
def mock_user_repo():
    repo = MagicMock()
    repo.save = AsyncMock()
    repo.find_by_email = AsyncMock(return_value=None)
    return repo

@pytest.fixture
def user_service(mock_user_repo):
    from src.services.user_service import UserService
    return UserService(repository=mock_user_repo)
```

---

## Fase 3: INTEGRATION TESTS

Testes que usam dependências reais (banco de dados, etc.):

```yaml
# docker-compose.test.yml
version: '3.8'
services:
  postgres-test:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: testdb
      POSTGRES_USER: test
      POSTGRES_PASSWORD: test
    ports:
      - "5433:5432"
    tmpfs:
      - /var/lib/postgresql/data  # in-memory para velocidade

  redis-test:
    image: redis:7-alpine
    ports:
      - "6380:6379"
```

```typescript
// src/repositories/__tests__/userRepository.integration.test.ts
import { createTestDatabase, cleanDatabase } from '../../test-utils/database';

describe('UserRepository (integration)', () => {
  let db: TestDatabase;

  beforeAll(async () => {
    db = await createTestDatabase();
  });

  afterAll(async () => {
    await db.close();
  });

  afterEach(async () => {
    await cleanDatabase(db);  // limpar estado entre testes
  });

  it('deve persistir e recuperar usuário', async () => {
    const repo = new UserRepository(db.connection);
    const saved = await repo.save({ email: 'test@example.com', name: 'Test' });

    expect(saved.id).toBeDefined();
    const found = await repo.findById(saved.id);
    expect(found?.email).toBe('test@example.com');
  });
});
```

---

## Fase 4: E2E TESTS

Para aplicações web com Playwright:

```bash
npm install -D @playwright/test
npx playwright install
```

```typescript
// playwright.config.ts
import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: [['html'], ['list']],
  use: {
    baseURL: process.env.APP_URL || 'http://localhost:3000',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
  },
  projects: [
    { name: 'chromium', use: { browserName: 'chromium' } },
    { name: 'firefox', use: { browserName: 'firefox' } },
  ],
  webServer: {
    command: 'npm run start:test',
    url: 'http://localhost:3000',
    reuseExistingServer: !process.env.CI,
  },
});

// e2e/auth.spec.ts
import { test, expect } from '@playwright/test';

test.describe('Authentication', () => {
  test('deve fazer login com credenciais válidas', async ({ page }) => {
    await page.goto('/login');
    await page.fill('[data-testid="email"]', 'user@test.com');
    await page.fill('[data-testid="password"]', 'senha123');
    await page.click('[data-testid="submit"]');

    await expect(page).toHaveURL('/dashboard');
    await expect(page.locator('[data-testid="user-name"]')).toBeVisible();
  });

  test('deve exibir erro para credenciais inválidas', async ({ page }) => {
    await page.goto('/login');
    await page.fill('[data-testid="email"]', 'wrong@test.com');
    await page.fill('[data-testid="password"]', 'wrong');
    await page.click('[data-testid="submit"]');

    await expect(page.locator('[data-testid="error-message"]')).toContainText('Credenciais inválidas');
  });
});
```

---

## Fase 5: TESTES DE PERFORMANCE

```bash
npm install -D k6
# ou: brew install k6
```

```javascript
// tests/performance/api-load.js
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Trend, Rate } from 'k6/metrics';

const responseTime = new Trend('response_time');
const errorRate = new Rate('error_rate');

export const options = {
  stages: [
    { duration: '30s', target: 10 },   // ramp up
    { duration: '1m', target: 50 },    // load
    { duration: '30s', target: 100 },  // stress
    { duration: '30s', target: 0 },    // ramp down
  ],
  thresholds: {
    'http_req_duration': ['p(95)<500'],  // 95% das requests < 500ms
    'http_req_failed': ['rate<0.01'],    // < 1% de erros
  },
};

export default function() {
  const response = http.get(`${__ENV.APP_URL}/api/health`);

  responseTime.add(response.timings.duration);
  errorRate.add(response.status !== 200);

  check(response, {
    'status is 200': (r) => r.status === 200,
    'response time < 500ms': (r) => r.timings.duration < 500,
  });

  sleep(1);
}
```

---

## Fase 6: CI/CD INTEGRATION

```yaml
# .github/workflows/test.yml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest

    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_DB: testdb
          POSTGRES_USER: test
          POSTGRES_PASSWORD: test
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5

    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with: { node-version: '20' }

      - name: Install dependencies
        run: npm ci

      - name: Run unit tests
        run: npm test -- --coverage

      - name: Run integration tests
        run: npm run test:integration
        env:
          DATABASE_URL: postgresql://test:test@localhost:5432/testdb

      - name: Upload coverage
        uses: codecov/codecov-action@v4
        with:
          token: ${{ secrets.CODECOV_TOKEN }}

  e2e:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
      - run: npm ci
      - run: npx playwright install --with-deps
      - run: npm run test:e2e
      - uses: actions/upload-artifact@v4
        if: failure()
        with:
          name: playwright-report
          path: playwright-report/
```

---

## Scripts no package.json

```json
{
  "scripts": {
    "test": "jest --passWithNoTests",
    "test:watch": "jest --watch",
    "test:coverage": "jest --coverage",
    "test:integration": "jest --config jest.integration.config.ts",
    "test:e2e": "playwright test",
    "test:performance": "k6 run tests/performance/api-load.js"
  }
}
```

---

## Resumo Final

Apresente:
- Frameworks instalados e arquivos de configuração criados
- Exemplos de testes criados para o projeto atual
- Comando para rodar cada tipo de teste
- Cobertura atual e meta de cobertura configurada
- Próximos passos: adicionar testes para funcionalidades críticas não cobertas
