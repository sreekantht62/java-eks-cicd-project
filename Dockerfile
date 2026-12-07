FROM openjdk:17-jdk-slim
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN apt-get update && apt-get install -y maven && mvn package -DskipTests
EXPOSE 8080
CMD ["java", "-cp", "target/classes", "com.example.App"]
