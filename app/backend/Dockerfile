FROM node:22-alpine

RUN apk add --no-cache --upgrade zlib openssl 

WORKDIR /app

COPY package*.json ./

RUN npm install --omit=dev

COPY . .

EXPOSE 5000

CMD ["npm", "start"]