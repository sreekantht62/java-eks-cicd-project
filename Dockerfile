FROM eclipse-temurin:21-jre

WORKDIR /app
COPY target/java-eks-app.jar /app/app.jar

# Run as a non-root numeric user inside the container.
USER 10001
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
