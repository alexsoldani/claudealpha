---
model: claude-sonnet-4-6
---

Gere documentação completa e atualizada para o projeto: README, documentação de API (OpenAPI/Swagger), JSDoc/docstrings, e guias de desenvolvimento.

**Tipo de documentação ou componente (opcional):** $ARGUMENTS

---

## Fase 1: ANÁLISE DO PROJETO

```bash
# Estado atual da documentação
ls README* CONTRIBUTING* CHANGELOG* docs/ 2>/dev/null
find . -name "*.md" -not -path "*/node_modules/*" -not -path "*/.git/*" | head -20

# Verificar se há doc existente
cat README.md 2>/dev/null | wc -l
```

---

## Fase 2: README.md

Gere ou atualize o `README.md` com a estrutura padrão:

```markdown
# Nome do Projeto

> Descrição em uma linha do que o projeto faz

[![CI](badge_url)](link) [![Coverage](badge_url)](link) [![License](badge_url)](link)

## Sobre

Descrição mais detalhada: o problema que resolve, para quem é, e o que o diferencia.

## Instalação

### Pré-requisitos
- Node.js 20+
- PostgreSQL 16+
- Redis 7+

### Setup local

\`\`\`bash
git clone https://github.com/org/repo.git
cd repo

# Copiar variáveis de ambiente
cp .env.example .env
# Editar .env com suas configurações

# Instalar dependências
npm install

# Iniciar serviços com Docker
docker-compose up -d

# Rodar migrations
npm run db:migrate

# Iniciar em desenvolvimento
npm run dev
\`\`\`

A aplicação estará disponível em http://localhost:3000

## Uso

### Exemplos básicos

\`\`\`bash
# Exemplo de chamada de API
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "senha123"}'
\`\`\`

## Desenvolvimento

### Estrutura do projeto

\`\`\`
src/
  controllers/    Controllers HTTP
  services/       Lógica de negócio
  repositories/   Acesso a dados
  models/         Modelos/entidades
  middleware/     Middlewares Express
  utils/          Utilitários compartilhados
tests/
  unit/           Testes unitários
  integration/    Testes de integração
  e2e/            Testes end-to-end
\`\`\`

### Comandos úteis

\`\`\`bash
npm run dev          # Desenvolvimento com hot-reload
npm test             # Rodar testes
npm run test:watch   # Testes em modo watch
npm run lint         # Verificar lint
npm run build        # Build de produção
npm run db:migrate   # Rodar migrations pendentes
npm run db:rollback  # Desfazer última migration
\`\`\`

## Contribuindo

1. Fork o repositório
2. Crie uma branch: \`git checkout -b feature/nova-funcionalidade\`
3. Faça suas mudanças com testes
4. Abra um Pull Request

Ver [CONTRIBUTING.md](CONTRIBUTING.md) para detalhes.

## Licença

[MIT](LICENSE) © [Nome da Organização]
```

---

## Fase 3: DOCUMENTAÇÃO DE API (OpenAPI 3.0)

Para APIs REST, gere especificação OpenAPI:

```bash
# Node.js: instalar swagger-jsdoc
npm install swagger-jsdoc swagger-ui-express
```

```typescript
// src/docs/openapi.ts
import swaggerJsdoc from 'swagger-jsdoc';

export const openApiSpec = swaggerJsdoc({
  definition: {
    openapi: '3.0.0',
    info: {
      title: 'API Name',
      version: '1.0.0',
      description: 'Descrição da API',
      contact: {
        name: 'API Support',
        email: 'api@example.com'
      }
    },
    servers: [
      { url: 'http://localhost:3000', description: 'Desenvolvimento' },
      { url: 'https://api.example.com', description: 'Produção' },
    ],
    components: {
      securitySchemes: {
        BearerAuth: {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
        }
      }
    }
  },
  apis: ['./src/routes/*.ts'],
});
```

```typescript
// Exemplo de documentação inline nas rotas
/**
 * @openapi
 * /api/users:
 *   get:
 *     summary: Lista todos os usuários
 *     tags: [Users]
 *     security:
 *       - BearerAuth: []
 *     parameters:
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *           default: 1
 *         description: Número da página
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 20
 *           maximum: 100
 *         description: Itens por página
 *     responses:
 *       200:
 *         description: Lista de usuários
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 data:
 *                   type: array
 *                   items:
 *                     $ref: '#/components/schemas/User'
 *                 pagination:
 *                   $ref: '#/components/schemas/Pagination'
 *       401:
 *         description: Não autorizado
 */
```

---

## Fase 4: JSDOC / DOCSTRINGS

Documente funções e classes públicas:

### TypeScript / JavaScript (JSDoc)

```typescript
/**
 * Cria um novo usuário no sistema.
 *
 * @param params - Dados do usuário a ser criado
 * @param params.email - Email único do usuário (deve ser válido)
 * @param params.name - Nome completo do usuário
 * @param params.role - Papel do usuário no sistema (padrão: 'user')
 * @returns O usuário criado com ID e timestamps
 * @throws {ValidationError} Se o email for inválido
 * @throws {ConflictError} Se o email já estiver em uso
 *
 * @example
 * const user = await createUser({
 *   email: 'joao@example.com',
 *   name: 'João Silva',
 *   role: 'admin'
 * });
 * console.log(user.id); // 'usr_abc123'
 */
async function createUser(params: CreateUserParams): Promise<User> {
  // ...
}
```

### Python (docstrings Google style)

```python
def create_user(email: str, name: str, role: str = "user") -> User:
    """Cria um novo usuário no sistema.

    Args:
        email: Email único do usuário. Deve ser um email válido.
        name: Nome completo do usuário.
        role: Papel do usuário ('user', 'admin', 'moderator'). Padrão: 'user'.

    Returns:
        O usuário criado com id e timestamps preenchidos.

    Raises:
        ValidationError: Se o email for inválido.
        ConflictError: Se o email já estiver em uso.

    Example:
        >>> user = create_user(email="joao@example.com", name="João Silva")
        >>> print(user.id)
        'usr_abc123'
    """
```

---

## Fase 5: CHANGELOG.md

Mantenha um CHANGELOG seguindo o padrão Keep a Changelog:

```markdown
# Changelog

Todas as mudanças notáveis deste projeto serão documentadas neste arquivo.

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.0.0/),
e este projeto adere ao [Semantic Versioning](https://semver.org/lang/pt-BR/).

## [Unreleased]

### Added
- Nova feature X

## [1.2.0] - 2026-03-15

### Added
- Autenticação via OAuth2 com Google e GitHub (#123)
- Endpoint de export CSV para relatórios (#145)

### Changed
- Melhorado o tempo de resposta do endpoint /api/users em 60% (#156)

### Fixed
- Corrigido bug de race condition no processamento de pagamentos (#167)

### Security
- Atualizado bcrypt para versão 5.1.1 (CVE-2023-xxxx)

## [1.1.0] - 2026-02-01
...
```

---

## Resumo Final

Apresente:
- Arquivos de documentação criados/atualizados
- Como acessar a documentação de API (URL do Swagger UI se configurado)
- Gaps de documentação identificados (componentes sem docs)
- Sugestão: configurar geração automática de docs no CI/CD
