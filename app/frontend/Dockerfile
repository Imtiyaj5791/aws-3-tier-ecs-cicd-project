FROM node:22-alpine AS build

RUN apk add --no-cache --upgrade zlib openssl libxml2

WORKDIR /app

COPY package*.json ./

RUN npm install

COPY . .

RUN npm run build

FROM nginx:alpine

RUN apk add --no-cache --upgrade zlib openssl libxml2

COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]