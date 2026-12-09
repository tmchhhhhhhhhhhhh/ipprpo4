# Образ для smoke-теста приложения Task Manager.
# JAR собирается основным Job (verify) и передаётся сюда как артефакт,
# поэтому внутри образа повторная сборка Maven не выполняется.
FROM eclipse-temurin:21-jre

ARG JAR_FILE=target/task-manager-cicd-1.0.0.jar

# Приложение запускается не от root.
RUN groupadd --system app && useradd --system --gid app --no-create-home app

WORKDIR /app
COPY ${JAR_FILE} /app/app.jar
USER app

# Порт задаётся переменной SERVER_PORT (Spring Boot читает её как server.port).
ENV SERVER_PORT=8080
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
