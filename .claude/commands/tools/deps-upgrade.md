---
model: claude-sonnet-4-6
---

Execute um upgrade seguro e sistemático das dependências do projeto, com análise de breaking changes, estratégia de rollback e validação de testes.

**Pacote específico (opcional):** $ARGUMENTS

---

## Fase 1: ANÁLISE DO ESTADO ATUAL

```bash
# Identificar gerenciador de pacotes e dependências desatualizadas
if [ -f package.json ]; then
  echo "=== Node.js — Dependências desatualizadas ==="
  npm outdated 2>/dev/null || npx npm-check-updates --format group 2>/dev/null

  echo "=== Vulnerabilidades conhecidas ==="
  npm audit --json 2>/dev/null | node -e "
    try {
      const d = JSON.parse(require('fs').readFileSync('/dev/stdin','utf8'));
      const v = d.vulnerabilities || {};
      const bySeverity = {};
      Object.values(v).forEach(vuln => {
        bySeverity[vuln.severity] = (bySeverity[vuln.severity] || 0) + 1;
      });
      console.log('Vulnerabilidades por severidade:', JSON.stringify(bySeverity));
    } catch(e) { process.exit(0); }
  " 2>/dev/null

elif [ -f pyproject.toml ] || [ -f requirements.txt ]; then
  echo "=== Python — Dependências desatualizadas ==="
  pip list --outdated 2>/dev/null

  echo "=== Vulnerabilidades conhecidas ==="
  pip-audit 2>/dev/null || safety check 2>/dev/null

elif [ -f go.mod ]; then
  echo "=== Go — Dependências desatualizadas ==="
  go list -u -m all 2>/dev/null | grep "\["

  echo "=== Vulnerabilidades conhecidas ==="
  govulncheck ./... 2>/dev/null
fi
```

---

## Fase 2: BASELINE DE TESTES

**Antes de qualquer upgrade, capture o estado atual dos testes.**

```bash
echo "=== Baseline de testes (antes do upgrade) ==="
if [ -f package.json ]; then
  npm test -- --passWithNoTests 2>&1 | tail -20

elif [ -f pyproject.toml ] || [ -f requirements.txt ]; then
  pytest -q 2>&1 | tail -20

elif [ -f go.mod ]; then
  go test ./... 2>&1
fi
```

Anote o número de testes passando antes de qualquer mudança.

---

## Fase 3: ESTRATÉGIA DE UPGRADE

Priorize upgrades na seguinte ordem:

### 3.1 — Correções de segurança (priority: CRÍTICO)

```bash
# Node.js — corrigir apenas vulnerabilidades de segurança
npm audit fix

# Verificar se fix automático foi suficiente
npm audit
```

### 3.2 — Patch versions (x.y.Z) — seguras de atualizar

```bash
# Node.js
npx npm-check-updates --target patch -u
npm install

# Python
pip install --upgrade $(pip list --outdated --format=columns | awk 'NR>2 {print $1}' | \
  while read pkg; do
    current=$(pip show $pkg | grep Version | awk '{print $2}')
    latest=$(pip index versions $pkg 2>/dev/null | grep -oP 'LATEST: \K\S+')
    current_major=$(echo $current | cut -d. -f1)
    current_minor=$(echo $current | cut -d. -f2)
    latest_major=$(echo $latest | cut -d. -f1)
    latest_minor=$(echo $latest | cut -d. -f2)
    [ "$current_major" = "$latest_major" ] && [ "$current_minor" = "$latest_minor" ] && echo $pkg
  done
)
```

### 3.3 — Minor versions (x.Y.z) — baixo risco

Normalmente compatíveis com semver, mas verifique o CHANGELOG:

```bash
# Node.js — listar minor updates disponíveis
npx npm-check-updates --target minor

# Para cada pacote com minor update, verificar changelog:
# https://github.com/<owner>/<package>/releases
# ou: npx changelog <package-name>
```

### 3.4 — Major versions (X.y.z) — requerem atenção especial

**Faça um por vez.** Verifique o migration guide antes de cada major upgrade.

```bash
# Identificar major updates
npx npm-check-updates --target major

# Exemplo para React 18 → 19:
# 1. Ler: https://react.dev/blog/2024/04/25/react-19-upgrade-guide
# 2. Atualizar apenas react e react-dom
npm install react@latest react-dom@latest
# 3. Corrigir breaking changes
# 4. Rodar testes
# 5. Commit
# 6. Próximo major upgrade
```

---

## Fase 4: DETECÇÃO DE BREAKING CHANGES

Para cada dependência com major update, analise:

```bash
# Buscar CHANGELOG ou release notes
PACKAGE_NAME="${ARGUMENTS:-<nome-do-pacote>}"

# npm
npm view $PACKAGE_NAME repository.url 2>/dev/null

# Buscar breaking changes no CHANGELOG local (se existir)
find ./node_modules/$PACKAGE_NAME -name "CHANGELOG*" -o -name "CHANGES*" 2>/dev/null | head -3 | xargs head -100 2>/dev/null
```

**Checklist de breaking changes a verificar:**
- [ ] Funções/métodos renomeados ou removidos
- [ ] Mudança de assinatura de funções (novos parâmetros obrigatórios)
- [ ] Mudança no formato de retorno
- [ ] Depreciação de APIs antigas
- [ ] Requisitos de versão do Node.js/Python/Go alterados
- [ ] Mudança no comportamento padrão

---

## Fase 5: UPGRADE INCREMENTAL

**Nunca atualize tudo de uma vez. Atualização incremental + testes.**

```bash
# Padrão recomendado:
# 1. Atualizar 1-3 pacotes relacionados
# 2. Rodar testes
# 3. Commitar se passar
# 4. Repetir

# Exemplo Node.js — upgrade incremental
npx npm-check-updates --filter "express,@types/express" -u
npm install
npm test -- --passWithNoTests
git add package.json package-lock.json
git commit -m "chore(deps): upgrade express to v5"
```

---

## Fase 6: VALIDAÇÃO PÓS-UPGRADE

```bash
echo "=== Validação pós-upgrade ==="

# 1. Testes
if [ -f package.json ]; then
  npm test -- --passWithNoTests
elif [ -f pyproject.toml ] || [ -f requirements.txt ]; then
  pytest -q
elif [ -f go.mod ]; then
  go test ./...
fi

# 2. Build
if [ -f package.json ]; then
  npm run build 2>/dev/null || echo "sem script de build"
fi

# 3. Type check (TypeScript)
if [ -f tsconfig.json ]; then
  npx tsc --noEmit
fi

# 4. Lint
if [ -f package.json ]; then
  npm run lint 2>/dev/null || echo "sem script de lint"
fi
```

---

## Fase 7: DOCUMENTAÇÃO

Após o upgrade, documente as mudanças:

```bash
# Gerar diff de dependências
git diff HEAD package.json 2>/dev/null || git diff HEAD requirements.txt 2>/dev/null || git diff HEAD go.mod 2>/dev/null
```

Commit final com sumário:
```bash
git add package.json package-lock.json  # ou requirements.txt, go.mod, go.sum
git commit -m "$(cat <<'EOF'
chore(deps): upgrade dependencies to latest versions

Security fixes:
- <pacote>: <versão antiga> → <versão nova> (CVE-xxx)

Major upgrades (breaking changes handled):
- <pacote>: <versão antiga> → <versão nova>
  - Changed: ...
  - Migration: ...

Minor/patch upgrades:
- <N> packages updated to latest compatible versions
EOF
)"
```

---

## Resumo Final

Apresente:
- Número de pacotes atualizados (por categoria: patch/minor/major)
- Vulnerabilidades corrigidas (CVEs resolvidos)
- Breaking changes encontrados e como foram tratados
- Status dos testes pós-upgrade
- Pacotes que não foram atualizados e por quê (ex: aguardando compatibilidade com dependência X)
