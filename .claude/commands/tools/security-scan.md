---
model: claude-sonnet-4-6
---

Execute uma varredura de segurança abrangente no projeto, cobrindo OWASP Top 10, dependências vulneráveis e secrets expostos. Forneça um relatório com severidade, localização e remediação.

**Escopo (opcional):** $ARGUMENTS

---

## 1. SECRETS E CREDENCIAIS EXPOSTOS

Varredura por secrets hardcoded no código:

```bash
# Padrões comuns de secrets
echo "=== Buscando secrets potenciais ==="
grep -rn --include="*.{js,ts,py,go,java,rb,php,env,yaml,yml,json,toml,xml}" \
  -E "(password|passwd|pwd|secret|api_key|apikey|access_token|auth_token|private_key|client_secret)\s*[=:]\s*['\"][^'\"]{8,}" \
  . 2>/dev/null | grep -v -E "(test|mock|example|placeholder|your_|xxxx|<)" | head -30

# Verificar arquivos .env não ignorados
echo "=== Arquivos .env rastreados pelo git ==="
git ls-files | grep -E "\.env" | grep -v ".example"

# Verificar histórico git por secrets (superficial)
echo "=== Commits com padrões suspeitos ==="
git log --all --oneline --grep="password\|secret\|key" | head -10
```

**Remediação para secrets encontrados:**
1. Remova o secret do código
2. Invalide/rotacione a credencial imediatamente
3. Use variáveis de ambiente: `process.env.API_KEY` / `os.environ['API_KEY']`
4. Adicione ao `.gitignore` se for arquivo de configuração local
5. Use `git filter-branch` ou BFG Repo Cleaner se estava no histórico git

---

## 2. OWASP TOP 10 — ANÁLISE DE CÓDIGO

### A01 — Broken Access Control
Verifique em controllers/handlers:
- Operações de leitura/escrita verificam se o usuário autenticado tem permissão?
- Endpoints admin têm middleware de autorização?
- IDs de recursos são validados contra ownership do usuário?

Padrões problemáticos:
```javascript
// RUIM: busca por ID sem verificar ownership
app.get('/api/documents/:id', async (req, res) => {
  const doc = await Document.findById(req.params.id); // qualquer usuário vê qualquer doc
});

// BOM:
app.get('/api/documents/:id', authMiddleware, async (req, res) => {
  const doc = await Document.findOne({ _id: req.params.id, userId: req.user.id });
  if (!doc) return res.status(404).json({ error: 'Not found' });
});
```

### A02 — Cryptographic Failures
- Senhas são armazenadas com bcrypt/argon2 (nunca SHA-1, MD5, ou base64)?
- Dados sensíveis em banco são criptografados?
- HTTPS enforçado? HTTP → HTTPS redirect?
- JWT com algoritmo seguro (RS256 ou HS256 com secret forte)?

### A03 — Injection
Verifique queries de banco de dados:
```bash
# Buscar concatenação de strings em queries SQL
grep -rn --include="*.{js,ts,py}" \
  -E "execute\(['\"].*\$|query\(['\"].*\+" \
  . 2>/dev/null | head -20

# Buscar uso de eval() ou similar
grep -rn --include="*.{js,ts}" \
  -E "eval\(|new Function\(|exec\(" \
  . 2>/dev/null | grep -v "node_modules" | head -20
```

### A05 — Security Misconfiguration
```bash
# Verificar headers de segurança (Express.js)
grep -rn "helmet\|cors\|x-frame\|x-xss" . --include="*.{js,ts}" | head -10

# Verificar modo de debug/verbose em produção
grep -rn "NODE_ENV\|debug.*true\|verbose.*true" . --include="*.{js,ts,py}" | grep -v node_modules | head -10
```

### A07 — Authentication Failures
- Sessions têm expiração adequada?
- Rate limiting em endpoints de login/registro?
- Lockout após N tentativas de login?
- Tokens de reset de senha expiram?

---

## 3. DEPENDÊNCIAS VULNERÁVEIS

Verifique dependências com vulnerabilidades conhecidas:

```bash
# Node.js
if [ -f package.json ]; then
  echo "=== npm audit ==="
  npm audit --json 2>/dev/null | node -e "
    const d = JSON.parse(require('fs').readFileSync('/dev/stdin','utf8'));
    const v = d.vulnerabilities || {};
    const summary = Object.entries(v).map(([k,val]) => \`\${val.severity}: \${k}@\${val.range}\`);
    console.log(summary.slice(0,20).join('\n'));
    console.log(\`Total: \${Object.keys(v).length} vulnerabilidades\`);
  " 2>/dev/null || npm audit 2>/dev/null | tail -20
fi

# Python
if [ -f requirements.txt ] || [ -f pyproject.toml ]; then
  echo "=== pip-audit ==="
  pip-audit 2>/dev/null || safety check 2>/dev/null || echo "instale pip-audit: pip install pip-audit"
fi

# Go
if [ -f go.mod ]; then
  echo "=== govulncheck ==="
  govulncheck ./... 2>/dev/null || echo "instale: go install golang.org/x/vuln/cmd/govulncheck@latest"
fi
```

---

## 4. ANÁLISE DE SUPERFÍCIE DE ATAQUE

Identifique todos os pontos de entrada:

```bash
# Rotas/endpoints definidos
echo "=== Endpoints encontrados ==="
grep -rn --include="*.{js,ts}" \
  -E "(app|router)\.(get|post|put|patch|delete|use)\(" \
  . 2>/dev/null | grep -v node_modules | head -30

# Inputs do usuário
grep -rn --include="*.{js,ts,py}" \
  -E "req\.body|req\.params|req\.query|request\.form|request\.args" \
  . 2>/dev/null | grep -v node_modules | head -30
```

Para cada endpoint público identificado, verifique:
- Validação/sanitização do input?
- Autenticação necessária?
- Rate limiting aplicado?

---

## RELATÓRIO DE SEGURANÇA

### Resumo Executivo

| Categoria | Crítico | Alto | Médio | Baixo |
|-----------|---------|------|-------|-------|
| Secrets   | N       | N    | N     | N     |
| OWASP A01 | N       | N    | N     | N     |
| OWASP A03 | N       | N    | N     | N     |
| Dependências | N   | N    | N     | N     |

### Vulnerabilidades Encontradas

**[CRÍTICO] — Requer ação imediata**
```
CVE/Descrição: ...
Arquivo: path/to/file.ext:linha
Impacto: ...
Remediação: ...
```

**[ALTO]**
```
Descrição: ...
Arquivo: ...
Remediação: ...
```

### Score de Segurança
- 🔴 **Crítico** — vulnerabilidades que comprometem o sistema
- 🟠 **Alto** — vulnerabilidades que expõem dados sensíveis
- 🟡 **Médio** — problemas que aumentam a superfície de ataque
- 🟢 **Baixo** — melhorias de hardening

### Próximos Passos Recomendados

1. Instalar ferramentas de SAST no CI/CD (Semgrep, CodeQL, Snyk)
2. Configurar `npm audit` / `pip-audit` como gate de qualidade
3. Implementar Security Headers com `helmet` (Node.js) ou equivalente
4. Revisar política de CORS para ambientes de produção
5. Configurar rotação automática de secrets com HashiCorp Vault ou AWS Secrets Manager
