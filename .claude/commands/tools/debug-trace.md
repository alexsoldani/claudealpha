---
model: claude-sonnet-4-6
---

Configure um sistema completo de debugging, logging estruturado e distributed tracing para o projeto. Adapte ao stack tecnológico identificado.

**Problema ou componente a debugar (opcional):** $ARGUMENTS

---

## Fase 1: DIAGNÓSTICO DO AMBIENTE

Identifique o stack em uso:

```bash
# Detectar tecnologias
ls package.json pyproject.toml go.mod Cargo.toml pom.xml build.gradle 2>/dev/null
cat package.json 2>/dev/null | grep -E '"(express|fastify|koa|nest|next|nuxt|django|flask|fastapi|gin|fiber|echo)"' | head -10
```

---

## Fase 2: LOGGING ESTRUTURADO

Configure logs estruturados em JSON (essencial para produção e ferramentas como Datadog, Grafana Loki, CloudWatch).

### Node.js / TypeScript

```bash
npm install pino pino-pretty
```

```typescript
// src/lib/logger.ts
import pino from 'pino';

export const logger = pino({
  level: process.env.LOG_LEVEL || 'info',
  ...(process.env.NODE_ENV !== 'production' && {
    transport: {
      target: 'pino-pretty',
      options: { colorize: true, translateTime: 'SYS:standard' }
    }
  }),
  base: {
    service: process.env.SERVICE_NAME || 'app',
    env: process.env.NODE_ENV || 'development',
  },
  redact: {
    paths: ['req.headers.authorization', '*.password', '*.token', '*.secret'],
    censor: '[REDACTED]'
  }
});

// Uso:
logger.info({ userId, orderId }, 'Order created successfully');
logger.error({ err, userId }, 'Failed to process payment');
```

### Python

```bash
pip install structlog python-json-logger
```

```python
# src/lib/logger.py
import structlog
import logging
import sys

def setup_logging():
    structlog.configure(
        processors=[
            structlog.contextvars.merge_contextvars,
            structlog.processors.add_log_level,
            structlog.processors.TimeStamper(fmt="iso"),
            structlog.processors.StackInfoRenderer(),
            structlog.processors.format_exc_info,
            structlog.processors.JSONRenderer() if os.environ.get("ENV") == "production"
            else structlog.dev.ConsoleRenderer()
        ],
        wrapper_class=structlog.make_filtering_bound_logger(logging.DEBUG),
        logger_factory=structlog.PrintLoggerFactory(sys.stdout),
    )

logger = structlog.get_logger()

# Uso:
logger.info("order_created", user_id=user_id, order_id=order_id)
logger.error("payment_failed", error=str(e), user_id=user_id)
```

### Go

```bash
go get go.uber.org/zap
```

```go
// pkg/logger/logger.go
package logger

import (
    "go.uber.org/zap"
    "go.uber.org/zap/zapcore"
    "os"
)

var Log *zap.Logger

func Init() {
    var cfg zap.Config
    if os.Getenv("ENV") == "production" {
        cfg = zap.NewProductionConfig()
    } else {
        cfg = zap.NewDevelopmentConfig()
        cfg.EncoderConfig.EncodeLevel = zapcore.CapitalColorLevelEncoder
    }

    var err error
    Log, err = cfg.Build()
    if err != nil {
        panic(err)
    }
    defer Log.Sync()
}

// Uso:
logger.Log.Info("order created", zap.String("userId", userID), zap.String("orderId", orderID))
logger.Log.Error("payment failed", zap.Error(err), zap.String("userId", userID))
```

---

## Fase 3: REQUEST TRACING (HTTP)

Adicione trace IDs para rastrear requests através do sistema:

### Express.js (Node.js)

```bash
npm install uuid cls-hooked
```

```typescript
// src/middleware/tracing.ts
import { v4 as uuidv4 } from 'uuid';
import { createNamespace } from 'cls-hooked';
import { logger } from '../lib/logger';

const ns = createNamespace('request');

export const tracingMiddleware = (req: any, res: any, next: any) => {
  const traceId = req.headers['x-trace-id'] || uuidv4();
  const startTime = Date.now();

  res.setHeader('x-trace-id', traceId);

  ns.run(() => {
    ns.set('traceId', traceId);
    ns.set('userId', req.user?.id);

    logger.info({
      traceId,
      method: req.method,
      path: req.path,
      ip: req.ip,
    }, 'Request started');

    res.on('finish', () => {
      logger.info({
        traceId,
        method: req.method,
        path: req.path,
        statusCode: res.statusCode,
        durationMs: Date.now() - startTime,
      }, 'Request completed');
    });

    next();
  });
};
```

---

## Fase 4: DISTRIBUTED TRACING COM OPENTELEMETRY

Para sistemas com múltiplos serviços:

```bash
# Node.js
npm install @opentelemetry/sdk-node @opentelemetry/auto-instrumentations-node @opentelemetry/exporter-jaeger
```

```typescript
// src/tracing.ts — importar ANTES de qualquer outro código
import { NodeSDK } from '@opentelemetry/sdk-node';
import { getNodeAutoInstrumentations } from '@opentelemetry/auto-instrumentations-node';
import { JaegerExporter } from '@opentelemetry/exporter-jaeger';

const sdk = new NodeSDK({
  serviceName: process.env.SERVICE_NAME || 'my-service',
  traceExporter: new JaegerExporter({
    endpoint: process.env.JAEGER_ENDPOINT || 'http://localhost:14268/api/traces',
  }),
  instrumentations: [getNodeAutoInstrumentations()],
});

sdk.start();
process.on('SIGTERM', () => sdk.shutdown());
```

```yaml
# docker-compose.yml — adicionar Jaeger para desenvolvimento local
services:
  jaeger:
    image: jaegertracing/all-in-one:latest
    ports:
      - "16686:16686"  # UI
      - "14268:14268"  # HTTP collector
    environment:
      - COLLECTOR_OTLP_ENABLED=true
```

---

## Fase 5: ERROR TRACKING

Configure captura centralizada de erros:

```bash
# Sentry — funciona com Node.js, Python, Go, etc.
npm install @sentry/node @sentry/tracing
```

```typescript
// src/instrument.ts
import * as Sentry from '@sentry/node';
import { nodeProfilingIntegration } from '@sentry/profiling-node';

Sentry.init({
  dsn: process.env.SENTRY_DSN,
  integrations: [nodeProfilingIntegration()],
  tracesSampleRate: process.env.NODE_ENV === 'production' ? 0.1 : 1.0,
  profilesSampleRate: 0.1,
  environment: process.env.NODE_ENV || 'development',
  beforeSend(event) {
    // Não enviar dados de desenvolvimento/testes
    if (process.env.NODE_ENV !== 'production') return null;
    return event;
  }
});
```

---

## Fase 6: DEBUGGING ESPECÍFICO DO PROBLEMA

Se `$ARGUMENTS` especificou um problema ou componente:

1. Adicione logging temporário nos pontos suspeitos:
   ```javascript
   logger.debug({ input, output, state }, 'checkpoint: <descrição>');
   ```

2. Para problemas de performance, adicione timing:
   ```javascript
   const start = performance.now();
   // ... operação ...
   logger.debug({ durationMs: performance.now() - start }, 'operation timing');
   ```

3. Para problemas de memória (Node.js):
   ```javascript
   setInterval(() => {
     const usage = process.memoryUsage();
     logger.info({
       heapUsedMB: Math.round(usage.heapUsed / 1024 / 1024),
       heapTotalMB: Math.round(usage.heapTotal / 1024 / 1024),
       rssMB: Math.round(usage.rss / 1024 / 1024),
     }, 'memory usage');
   }, 30000); // a cada 30s
   ```

---

## Resumo Final

Apresente:
- Configurações instaladas e arquivos criados
- Como visualizar os logs localmente
- Variáveis de ambiente necessárias (ex: `SENTRY_DSN`, `JAEGER_ENDPOINT`, `LOG_LEVEL`)
- Próximos passos: configurar no CI/CD, integrar com plataforma de observabilidade (Datadog, Grafana, etc.)
