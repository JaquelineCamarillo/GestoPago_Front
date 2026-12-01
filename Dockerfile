# Etapa 1: Compilar Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app
COPY pubspec.* ./
RUN flutter pub get

COPY . .
# Se puede pasar la URL del backend de Render como argumento de construcción
ARG API_BASE_URL=https://gestopago-t4x1.onrender.com
RUN flutter build web --release --pwa-strategy=none --dart-define=API_BASE_URL=$API_BASE_URL

# Etapa 2: Servidor Web Nginx ligero
FROM nginx:alpine

# Copiar build de Flutter Web
COPY --from=build /app/build/web /usr/share/nginx/html

# Configuración Nginx para Single Page Application (SPA Flutter)
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
