# syntax=docker/dockerfile:1

# ---------- Stage 1: Build (Maven + JDK) ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build

# Copy only the POM first so the dependency layer is cached
# as long as pom.xml does not change.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

# Copy sources and build (incl. unit tests)
COPY src ./src
RUN mvn -B package dependency:copy-dependencies -DincludeScope=runtime && ls -la target target/dependency

# ---------- Stage 2: Runtime (JRE only) ----------
FROM eclipse-temurin:21-jre-alpine AS runtime
WORKDIR /app

# Run as non-root user
RUN addgroup -S app && adduser -S app -G app

COPY --from=build --chown=app:app /build/target/ci-cd-uebung-1.0.0.jar /app/app.jar
COPY --from=build --chown=app:app /build/target/dependency/ /app/lib/
USER app

# Classpath: eigene JAR + alle Libs
ENTRYPOINT ["java", "-cp", "/app/app.jar:/app/lib/*", "com.example.cicd.App"]
