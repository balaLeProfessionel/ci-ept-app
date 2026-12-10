# Étape dev : serveur Vite avec hot-reload, utilisée en local
# build de l'application front-end
FROM node:20-alpine AS dev

## repertoire de travail dans le conteneur
WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .

EXPOSE 5173

CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]

#  Étape "build" : compilation de l'app pour la prod 
FROM node:20-alpine AS build

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .

# Récupère les variables passées au build
ARG VITE_SUPABASE_URL
ARG VITE_SUPABASE_ANON_KEY
ENV VITE_SUPABASE_URL=$VITE_SUPABASE_URL
ENV VITE_SUPABASE_ANON_KEY=$VITE_SUPABASE_ANON_KEY

RUN npm run build

# image finale pour servir les fichiers statiques via Nginx (prod)
FROM nginx:alpine

COPY --from=build /app/dist /usr/share/nginx/html

# Config Nginx pour gérer le routing côté client (react-router)
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
