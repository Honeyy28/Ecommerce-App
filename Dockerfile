# Maven build stage
FROM maven:3.8.7-eclipse-temurin-17 AS builder

WORKDIR /usr/src/app

COPY pom.xml ./
RUN mvn dependency:go-offline -B

COPY src ./src
RUN mvn clean package -DskipTests

# Tomcat runtime stage
FROM tomcat:9-jre17-temurin-noble

# Update Ubuntu packages
RUN apt-get update && \
    apt-get install -y --only-upgrade login passwd && \
    rm -rf /var/lib/apt/lists/*

COPY mydatabase.db /usr/local/tomcat/mydatabase.db

WORKDIR /usr/local/tomcat/webapps/

COPY --from=builder /usr/src/app/target/*.war /usr/local/tomcat/webapps/ROOT.war

EXPOSE 8080

CMD ["catalina.sh", "run"]
