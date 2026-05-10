# ==========================================
# STAGE 1: Build Step
# ==========================================
FROM ghcr.io/cirruslabs/flutter:stable AS build-stage

# Set the initial working directory
WORKDIR /app

# Copy everything into the container
COPY . .

# IMPORTANT FIX: Move inside the nested frontend folder!
WORKDIR /app/frontend

# Tell Git this folder is safe
RUN git config --global --add safe.directory /app/frontend

# Fetch Flutter dependencies
RUN flutter pub get

# Build the Flutter web application
RUN flutter build web

# ==========================================
# STAGE 2: Execution Step
# ==========================================
FROM nginx:alpine

# Copy the compiled files from the nested folder in Stage 1
COPY --from=build-stage /app/frontend/build/web /usr/share/nginx/html

# Expose port 80 for the web server
EXPOSE 80

# Start the Nginx server
CMD ["nginx", "-g", "daemon off;"]