# Build stage
FROM eclipse-temurin:17-jdk AS gradle_build

WORKDIR /chaincode

# Install Gradle and copy project
COPY src/ src/
COPY build.gradle settings.gradle ./
COPY gradlew ./
COPY gradle/ gradle/

# Build (skip tests for smaller image)
RUN chmod +x gradlew && ./gradlew shadowJar -x test --no-daemon

# Runtime stage
FROM eclipse-temurin:17-jre
ARG CC_SERVER_PORT=9999

# Install tini via apt so architecture matches the image (ADD from GitHub is often amd64-only → Rosetta errors on arm64 Macs)
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends tini \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -r javauser && useradd -r -g javauser javauser

COPY --from=gradle_build /chaincode/build/libs/chaincode.jar /chaincode.jar
COPY docker/docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh && chown javauser:javauser /chaincode.jar /docker-entrypoint.sh

ENV PORT=$CC_SERVER_PORT
EXPOSE $CC_SERVER_PORT

USER javauser
ENTRYPOINT [ "/usr/bin/tini", "--", "/docker-entrypoint.sh" ]
