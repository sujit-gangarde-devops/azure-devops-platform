# Stage 1: install production dependencies only
FROM node:20-alpine AS deps
WORKDIR /app
COPY app/package*.json ./
RUN npm ci --omit=dev

# Stage 2: small runtime image, runs as non-root user
FROM node:20-alpine
WORKDIR /app
ENV NODE_ENV=production PORT=3000
COPY --from=deps /app/node_modules ./node_modules
COPY app/ .
USER node
EXPOSE 3000
CMD ["node", "server.js"]
