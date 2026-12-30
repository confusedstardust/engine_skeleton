# syntax=docker/dockerfile:1.7

FROM node:22-alpine AS deps
WORKDIR /app

COPY forge_frontend_next/package.json forge_frontend_next/package-lock.json ./
COPY forge_frontend_next/vendor ./vendor
RUN npm ci --no-audit --no-fund


FROM node:22-alpine AS builder
WORKDIR /app

ARG FORGE_BACKEND_URL=http://backend:8010
ARG NEXT_PUBLIC_BASE_PATH=
ENV FORGE_BACKEND_URL=${FORGE_BACKEND_URL}
ENV NEXT_PUBLIC_BASE_PATH=${NEXT_PUBLIC_BASE_PATH}

COPY --from=deps /app/node_modules ./node_modules
COPY forge_frontend_next ./
COPY nar_agent/gesture ./gesture-input

RUN npm run build


FROM node:22-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production \
    HOSTNAME=0.0.0.0 \
    PORT=3001 \
    FORGE_BACKEND_URL=http://backend:8010 \
    NEXT_PUBLIC_BASE_PATH=/narrativeos

COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

USER node
EXPOSE 3001
CMD ["node", "server.js"]
