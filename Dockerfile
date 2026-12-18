# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

# Copy package files
COPY package.json package-lock.json tsconfig.json ./

# Install dependencies
RUN npm ci --ignore-scripts

# Copy source code
COPY src/ ./src/

# Clean and build TypeScript with timestamp to bust cache
RUN rm -rf dist && echo "Building at $(date)" && npx tsc -p tsconfig.json && echo "Build completed at $(date)"

# Production stage
FROM node:20-alpine

WORKDIR /app

# Copy package files and install production dependencies only
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# Copy built code
COPY --from=builder /app/dist ./dist

# Default environment (override with docker-compose or .env)
ENV MCP_TRANSPORT=http
ENV MCP_PORT=3970

EXPOSE 3970

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:3970/health || exit 1

CMD ["node", "dist/index.js"]
