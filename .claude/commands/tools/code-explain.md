---
model: claude-sonnet-4-6
---

Explique o código especificado de forma clara e progressiva, adaptando o nível de detalhe ao contexto. Use diagramas, exemplos concretos e analogias quando útil.

**Código ou arquivo a explicar:** $ARGUMENTS

---

## Instrução Inicial

Se `$ARGUMENTS` especificar um arquivo ou função, leia e analise. Caso contrário, peça ao usuário o que deseja entender.

---

## Nível 1: VISÃO GERAL (30 segundos)

Comece com uma explicação em 2-3 frases que qualquer desenvolvedor consiga entender:

- O que este código **faz** (propósito/responsabilidade)
- Qual **problema** ele resolve
- Onde ele se encaixa no sistema maior

Exemplo:
> "Este é o módulo de autenticação JWT. Ele é responsável por gerar tokens de acesso quando um usuário faz login e validar esses tokens nas requisições subsequentes. Ele age como um 'segurança' da aplicação, verificando identidade a cada request."

---

## Nível 2: ESTRUTURA E FLUXO

Explique como o código está organizado:

### Componentes principais

Liste as funções/classes/módulos e a responsabilidade de cada um:

| Componente | Responsabilidade |
|------------|-----------------|
| `generateToken(user)` | Cria um JWT assinado com dados do usuário |
| `verifyToken(token)` | Valida e decodifica um JWT |
| `authMiddleware` | Middleware Express que protege rotas |

### Fluxo de execução

Use um diagrama Mermaid para mostrar o fluxo:

```mermaid
sequenceDiagram
    participant C as Cliente
    participant M as authMiddleware
    participant S as UserService
    participant DB as Database

    C->>M: POST /api/login {email, password}
    M->>S: validateCredentials(email, password)
    S->>DB: SELECT * FROM users WHERE email = ?
    DB-->>S: user record
    S-->>M: user (ou null)
    alt Credenciais válidas
        M->>M: generateToken(user)
        M-->>C: 200 { token }
    else Inválidas
        M-->>C: 401 Unauthorized
    end
```

---

## Nível 3: ANÁLISE LINHA A LINHA

Para as partes mais complexas ou não óbvias, explique em detalhe:

### Seção [nome da seção mais complexa]

```javascript
// Código original
const token = jwt.sign(
  { userId: user.id, role: user.role },
  process.env.JWT_SECRET,
  { expiresIn: '7d', algorithm: 'HS256' }
);
```

**O que acontece aqui:**
1. `jwt.sign()` — cria um token JWT assinado
2. Primeiro argumento `{ userId, role }` — o **payload** (dados que ficam no token, visíveis mas não alteráveis)
3. `process.env.JWT_SECRET` — a **chave secreta** usada para assinar; sem ela, ninguém pode forjar tokens
4. `expiresIn: '7d'` — o token expira em 7 dias (campo `exp` no payload)
5. `algorithm: 'HS256'` — usa HMAC-SHA256 para a assinatura

**Por que assim?** O `role` está no payload para evitar uma query ao banco em cada request — a rota pode verificar permissão diretamente do token.

---

## Nível 4: PADRÕES E DECISÕES DE DESIGN

Identifique padrões de design usados e explique por que foram escolhidos:

### Padrões identificados

- **Middleware Pattern**: a verificação de autenticação é separada da lógica de negócio, permitindo reutilização em qualquer rota
- **Token-based Auth vs Sessions**: escolha stateless — o servidor não precisa armazenar estado de sessão, facilitando escalabilidade horizontal
- **Dependency Injection**: o secret é injetado via variável de ambiente em vez de hardcoded — facilita testes e rotação de secrets

### Trade-offs das decisões tomadas

| Decisão | Vantagem | Desvantagem |
|---------|----------|-------------|
| JWT stateless | Escalável, sem DB lookup | Token não pode ser invalidado antes de expirar |
| 7 dias de expiração | UX melhor (menos logins) | Janela maior se token for comprometido |
| Role no token | Performance (sem DB query) | Role não atualiza imediatamente se mudar no DB |

---

## Nível 5: CASOS DE BORDA E COMPORTAMENTO INESPERADO

Explique o que acontece em situações não óbvias:

- **Token expirado**: `jwt.verify()` lança `TokenExpiredError` — o cliente deve fazer refresh ou novo login
- **Token adulterado**: lança `JsonWebTokenError` — sempre retornar 401, nunca 500
- **JWT_SECRET ausente**: o código falha silenciosamente se `process.env.JWT_SECRET` for undefined — tokens são gerados com `undefined` como secret, vulnerabilidade crítica. Adicionar validação no startup.

---

## Nível 6: COMO USAR (exemplos práticos)

Mostre como o código é invocado na prática:

```typescript
// Proteger uma rota
app.get('/api/profile', authMiddleware, async (req, res) => {
  // req.user está disponível aqui, populado pelo authMiddleware
  const user = await userService.findById(req.user.userId);
  res.json(user);
});

// Proteger rotas por role
app.delete('/api/admin/users/:id',
  authMiddleware,
  requireRole('admin'),  // middleware adicional
  async (req, res) => { ... }
);

// Cliente: incluir token no header
const response = await fetch('/api/profile', {
  headers: { 'Authorization': `Bearer ${token}` }
});
```

---

## GLOSSÁRIO (se necessário)

Defina termos técnicos usados no código:

| Termo | Definição |
|-------|-----------|
| JWT | JSON Web Token — formato padrão para tokens de autenticação stateless |
| HMAC | Hash-based Message Authentication Code — algoritmo para verificar integridade |
| Payload | Parte do JWT com os dados do usuário (visível, mas protegida contra adulteração) |
| Middleware | Função que intercede no ciclo request/response de uma rota |

---

## PERGUNTAS FREQUENTES

Antecipe dúvidas comuns:

**P: O payload do JWT é seguro para dados sensíveis?**
R: Não. O payload é apenas base64-encoded, não criptografado. Qualquer um com o token pode decodificá-lo. Nunca coloque senhas, dados de cartão ou PII sensível no payload.

**P: Como invalidar um token antes de expirar?**
R: JWTs stateless não podem ser invalidados nativamente. As soluções são: (1) manter uma blacklist no Redis/banco de tokens revogados, (2) usar expiração curta (15min) com refresh tokens, (3) incluir um `version` no token e no usuário — tokens com version desatualizada são rejeitados.
