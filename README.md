# Task Manager CI/CD (ЛР4, вариант 11)

Spring Boot 3.5.16 / Java 21 / Maven. REST API `/api/tasks`.

- Локальная сборка: `mvn -B -ntp clean verify` (JAR: `target/task-manager-cicd-1.0.0.jar`)
- Workflow: `.github/workflows/ci.yml` (Job `verify`; Job `docker-build-smoke-test` — только вручную с `run_docker = true`)
- Docker (после сборки JAR): `docker build -t task-manager-cicd:ci .`
- Проверка контейнера: `bash scripts/docker-smoke-test.sh`

`pom.xml`, `application.properties` и форматирование исходников восстановлены по вашим материалам
(исходный `код.txt` был без отступов и с перенесёнными строками) — сверьте с вашим оригинальным репозиторием.
