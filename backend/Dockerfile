# ---- Build stage ----
# Compiles the app with Maven; this layer is discarded from the final image,
# so build tools never ship in production.
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app

# Copy only the POM first so Maven's dependency layer is cached across builds
# unless pom.xml itself changes (faster rebuilds).
COPY pom.xml .
RUN mvn -B dependency:go-offline

COPY src ./src
RUN mvn -B clean package -DskipTests

# ---- Runtime stage ----
# Small JRE-only base image: no compiler, no Maven, minimal attack surface.
FROM eclipse-temurin:17-jre-jammy
WORKDIR /app

# Patch OS packages so Trivy's image scan (CI gate) has no fixable HIGH/CRITICAL.
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

# Run as a non-root user (container hardening / supply-chain bonus item)
RUN groupadd -r spring && useradd -r -g spring spring
USER spring

COPY --from=build /app/target/*.jar app.jar

# Secrets (DB_URL, DB_USERNAME, DB_PASSWORD, JWT_SECRET) are injected at
# container-start time via environment variables / compose / orchestrator -
# never baked into this image (A4, shared control: Secrets management).
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
