FROM node:18-alpine
WORKDIR /app

# Install dependencies
RUN apk add --no-cache python3 sqlite

# Copy package files
COPY package*.json ./
RUN npm ci --only=production

# Copy application
COPY api/ ./api/
COPY database/ ./database/
COPY web/ ./web/
COPY config.js ./

# Create data directory
RUN mkdir -p /data

# Expose ports
EXPOSE 3001 8080

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3001/api/admin/stats', (r) => {r.statusCode === 200 ? process.exit(0) : process.exit(1)})"

# Start both services
CMD ["sh", "-c", "node api/server-simple.js & python3 -m http.server 8080 --directory web"]
