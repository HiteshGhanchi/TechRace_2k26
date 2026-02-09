FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

# Build the project (Compiles TS -> JS in 'dist' folder)
RUN npm run build

FROM node:22-alpine AS runner

WORKDIR /app

COPY package*.json ./

RUN npm install --omit=dev

# 3. Copy the compiled JS from the 'builder' stage
# We do NOT copy the 'src' folder here.
COPY --from=builder /app/dist ./dist

ENV PORT=5000
EXPOSE 5000

CMD ["npm", "start"]