# Stage 1: Builder
# This stage installs dependencies and prepares the app
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install production dependencies only
RUN npm ci --only=production

# Stage 2: Runtime
# This stage runs the actual application with minimal dependencies
FROM node:18-alpine

# Set working directory
WORKDIR /app

# Set environment variables
ENV NODE_ENV=production
ENV PORT=8080

# Copy production dependencies from builder stage
#COPY --from=builder /app/node_modules ./node_modules

# Copy application code
COPY app.js .

# Health check - Kubernetes will use this to verify the container is healthy
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:8080/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})"

# Create non-root user for security (don't run as root)
RUN addgroup -g 1001 -S nodejs && adduser -S nodejs -u 1001

# Switch to non-root user
USER nodejs

# Expose port 8080
EXPOSE 8080

# Start the application
CMD ["node", "app.js"]