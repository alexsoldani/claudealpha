---
model: claude-sonnet-4-6
---

Projete ou revise uma API REST ou GraphQL seguindo as melhores práticas: convenções consistentes, segurança, versionamento, documentação OpenAPI e experiência de desenvolvedor excelente.

**API ou recurso a projetar:** $ARGUMENTS

---

## Fase 1: ENTENDIMENTO DO DOMÍNIO

Antes de projetar endpoints, entenda o domínio:

1. **Recursos principais**: quais entidades/recursos existem?
2. **Relacionamentos**: como os recursos se relacionam?
3. **Operações**: o que os consumidores da API precisam fazer?
4. **Clientes**: quem vai consumir a API? (mobile, web, third-party, interno)
5. **Volume esperado**: quantas requests/segundo?

Se houver models/schemas existentes, leia-os para entender o domínio:
```bash
find src/ -name "*.model.*" -o -name "*.entity.*" -o -name "*.schema.*" 2>/dev/null | head -10
```

---

## Fase 2: DESIGN DE ENDPOINTS REST

### Convenções de nomenclatura

```
GET    /api/v1/orders          # Listar recursos (coleção)
POST   /api/v1/orders          # Criar recurso
GET    /api/v1/orders/{id}     # Buscar recurso específico
PUT    /api/v1/orders/{id}     # Substituir recurso completo
PATCH  /api/v1/orders/{id}     # Atualizar parcialmente
DELETE /api/v1/orders/{id}     # Remover recurso

# Recursos aninhados (quando faz sentido semântico)
GET    /api/v1/orders/{id}/items        # Itens de um pedido
POST   /api/v1/orders/{id}/items        # Adicionar item
DELETE /api/v1/orders/{id}/items/{itemId}

# Ações não-CRUD (verbos como recursos)
POST   /api/v1/orders/{id}/cancel       # Cancelar pedido
POST   /api/v1/orders/{id}/ship         # Despachar pedido
POST   /api/v1/payments/{id}/refund     # Reembolsar
```

### Regras de design

1. **Sempre use substantivos no plural** para coleções: `/users`, não `/user`
2. **Nunca verbos na URL**: `/api/getUser` é errado → use `GET /api/users/{id}`
3. **Hierarquia máxima de 3 níveis**: `/resources/{id}/sub-resources/{id}`
4. **IDs opacos e estáveis**: use UUIDs ou IDs prefixados (`usr_abc123`) em vez de integers sequenciais
5. **Consistência**: mantenha o mesmo padrão em toda a API

### Estrutura de response padrão

```typescript
// Sucesso — recurso único
{
  "data": {
    "id": "ord_abc123",
    "status": "pending",
    "total": 150.00,
    "currency": "BRL",
    "createdAt": "2026-03-15T10:30:00Z",
    "updatedAt": "2026-03-15T10:30:00Z"
  }
}

// Sucesso — coleção com paginação
{
  "data": [...],
  "pagination": {
    "page": 1,
    "limit": 20,
    "total": 145,
    "totalPages": 8,
    "hasNext": true,
    "hasPrev": false
  }
}

// Erro padronizado
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Dados inválidos",
    "details": [
      { "field": "email", "message": "Email inválido" },
      { "field": "name", "message": "Nome é obrigatório" }
    ],
    "traceId": "trace_xyz789"
  }
}
```

### HTTP Status Codes corretos

| Situação | Status |
|----------|--------|
| Recurso criado | 201 Created |
| Operação sem retorno | 204 No Content |
| Recurso não encontrado | 404 Not Found |
| Validação falhou | 422 Unprocessable Entity |
| Não autenticado | 401 Unauthorized |
| Sem permissão | 403 Forbidden |
| Conflito (ex: email duplicado) | 409 Conflict |
| Rate limit excedido | 429 Too Many Requests |
| Erro interno | 500 Internal Server Error |

---

## Fase 3: AUTENTICAÇÃO E SEGURANÇA

```typescript
// Middleware de autenticação padronizado
// Todo endpoint protegido deve verificar:
// 1. Presença do token
// 2. Validade do token
// 3. Permissão para o recurso específico

// Headers de segurança obrigatórios
app.use(helmet({
  contentSecurityPolicy: true,
  hsts: { maxAge: 31536000, includeSubDomains: true },
}));

// CORS configurado explicitamente
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:3000'],
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  credentials: true,
}));

// Rate limiting por endpoint
import rateLimit from 'express-rate-limit';

const authRateLimit = rateLimit({
  windowMs: 15 * 60 * 1000,  // 15 minutos
  max: 10,  // 10 tentativas por janela
  message: { error: { code: 'RATE_LIMIT_EXCEEDED', message: 'Muitas tentativas' } },
  standardHeaders: true,
});

app.post('/api/v1/auth/login', authRateLimit, loginHandler);
```

---

## Fase 4: VERSIONAMENTO

```typescript
// Estratégia: versionamento na URL (/api/v1/)
// Simples, explícito, fácil de configurar no API Gateway

// Regras:
// - v1 → v2: breaking changes (campos removidos, comportamento alterado)
// - Manter v1 por pelo menos 6 meses após lançar v2
// - Deprecation notice nos headers:
res.setHeader('Deprecation', 'true');
res.setHeader('Sunset', 'Sat, 01 Jan 2027 00:00:00 GMT');
res.setHeader('Link', '</api/v2/users>; rel="successor-version"');
```

---

## Fase 5: ESPECIFICAÇÃO OPENAPI

Gere a especificação para os endpoints projetados:

```yaml
# openapi.yaml
openapi: 3.0.3
info:
  title: API Name
  version: 1.0.0
  description: |
    Descrição da API.

    ## Autenticação
    Use o endpoint `/auth/login` para obter um token JWT.
    Inclua o token no header: `Authorization: Bearer <token>`

  contact:
    name: API Team
    email: api@example.com

servers:
  - url: https://api.example.com/v1
    description: Produção
  - url: http://localhost:3000/api/v1
    description: Desenvolvimento

security:
  - BearerAuth: []

paths:
  /orders:
    get:
      operationId: listOrders
      summary: Lista pedidos do usuário autenticado
      tags: [Orders]
      parameters:
        - name: status
          in: query
          schema:
            type: string
            enum: [pending, processing, shipped, delivered, cancelled]
        - $ref: '#/components/parameters/PageParam'
        - $ref: '#/components/parameters/LimitParam'
      responses:
        '200':
          description: Lista de pedidos
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/OrderListResponse'

components:
  securitySchemes:
    BearerAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT

  parameters:
    PageParam:
      name: page
      in: query
      schema:
        type: integer
        minimum: 1
        default: 1
    LimitParam:
      name: limit
      in: query
      schema:
        type: integer
        minimum: 1
        maximum: 100
        default: 20

  schemas:
    Order:
      type: object
      properties:
        id:
          type: string
          example: ord_abc123
        status:
          type: string
          enum: [pending, processing, shipped, delivered, cancelled]
        total:
          type: number
          format: float
          example: 150.00
        currency:
          type: string
          example: BRL
        createdAt:
          type: string
          format: date-time
      required: [id, status, total, currency, createdAt]
```

---

## Resumo Final

Apresente:
- Lista de endpoints projetados com método, path e descrição
- Decisões de design tomadas com justificativas
- Pontos de atenção para implementação
- Arquivo `openapi.yaml` gerado (ou atualizado)
- Próximos passos: mock server, testes de contrato (Pact), SDK gerado automaticamente
