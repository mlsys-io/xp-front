FROM --platform=linux/amd64 node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
COPY . .
RUN npm run build
# Precompress assets at max brotli (q11) + gzip (-9) for zero-CPU static serving.
RUN apk add --no-cache brotli && \
    find dist -type f \( -name '*.js' -o -name '*.css' -o -name '*.svg' -o -name '*.json' \) \
      -exec sh -c 'gzip -9 -c "$1" > "$1.gz"; brotli -q 11 -c "$1" > "$1.br"' _ {} \;

# The same base as lumid-ui. Pinned by digest, so a tag that moves cannot change it.
FROM --platform=linux/amd64 fholzer/nginx-brotli:v1.28.3@sha256:c7a88271ceb1551d4e1a0942d5af4096ef8fbb7b97ca157d99903a1407a743a2
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
