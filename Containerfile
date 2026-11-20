# PCP packaging only: wraps the unchanged stdio server in a Streamable HTTP adapter.
FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json tsconfig.json ./
RUN npm ci
COPY src ./src
RUN npm run build && npm prune --omit=dev

FROM node:22-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app
RUN npm install -g supergateway@4.2.2 && npm cache clean --force
COPY --from=build /app/package.json ./
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
USER node
EXPOSE 7781
# DISCORD_TOKEN is injected by PCP (env_secrets). --stateful: one stdio child per MCP session
# (stateless mode would spawn a child, and a /users/@me login check, on every request).
# /health only checks the gateway (healthCheck=server would spawn the child repeatedly).
CMD ["supergateway", "--stdio", "node /app/dist/index.js", "--outputTransport", "streamableHttp", "--stateful", "--host", "0.0.0.0", "--port", "7781", "--streamableHttpPath", "/mcp", "--healthEndpoint", "/health", "--logLevel", "info"]
