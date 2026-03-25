# SonarQube — análise local (Java e Python)

Guia para subir o SonarQube com Docker e analisar projetos **Java** (Maven/Gradle) e **Python** no ambiente de desenvolvimento. Não usar em produção.

Substitua `<projectKey>` (e equivalentes) pelo identificador real do projeto em comandos e ficheiros.

## Índice

- [Início rápido e caminhos imediatos](#início-rápido-e-caminhos-imediatos)
- [Versão do servidor e links da documentação](#versão-do-servidor-e-links-da-documentação)
- [Pré-requisitos](#pré-requisitos)
- [Acesso e autenticação](#acesso-e-autenticação)
- [Java](#java)
- [Python](#python)
- [SonarScanner via Docker](#sonarscanner-via-docker)
- [Estrutura de pastas (referência)](#estrutura-de-pastas-referência)
- [Apple Silicon (ARM64)](#apple-silicon-arm64)
- [Troubleshooting](#troubleshooting)
- [Notas finais](#notas-finais)

---

## Início rápido e caminhos imediatos

1. Na pasta deste README (junto ao [docker-compose.yml](docker-compose.yml)), no mono-repo *ambiente* costuma ser `docs/sonar`:

   ```bash
   docker compose up -d
   ```

2. Aguarde o serviço responder em http://localhost:9000 (healthcheck / UI).
3. Credenciais iniciais: utilizador `admin`, senha `Sonarqube123@`.

4. Exporte `SONAR_HOST_URL` e `SONAR_TOKEN` como em [Acesso e autenticação](#acesso-e-autenticação) (o token local aparece **uma vez** nessa secção).

**Java (recomendado: plugin Maven)** — na raiz do projeto:

```bash
mvn clean compile sonar:sonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN"
```

Detalhes, Gradle, cobertura JaCoCo e uso do scanner em [Java](#java).

**Python (recomendado: `sonar-scanner` no host)** — na raiz do projeto (`src/` e `tests/` como exemplo):

```bash
sonar-scanner \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src \
  -Dsonar.tests=tests
```

Cobertura, `sonar-project.properties`, `pysonar` e scanner só com Docker em [Python](#python) e [SonarScanner via Docker](#sonarscanner-via-docker).

---

## Versão do servidor e links da documentação

O [docker-compose.yml](docker-compose.yml) usa **`sonarqube:10.6.0-community`**. O **pysonar** exige SonarQube **10.6+**; manter uma imagem ≥ 10.6 evita *SonarQube version too old*.

Os links para a documentação oficial da Sonar costumam apontar para uma versão recente (ex.: **10.8**): o conteúdo do scanner e das propriedades `-Dsonar.*` mantém-se aplicável; em caso de divergência, siga a doc da sua versão instalada. Referência útil do scanner: [SonarScanner CLI](https://docs.sonarsource.com/sonarqube-server/10.8/analyzing-source-code/scanners/sonarscanner).

---

## Pré-requisitos

- Docker e Docker Compose (v2: `docker compose`).
- **Java:** Maven 3.6+ ou Gradle; JDK 11+ (ou 17+ conforme o projeto). Com **SonarScanner** (CLI ou Docker) **sem** plugin Maven/Gradle, é preciso compilar no host antes (`target/classes` / equivalente Gradle). Opcional no mono-repo *ambiente*: [JAVA-SDKMAN-SETUP.md](../JAVA-SDKMAN-SETUP.md).
- **Python:** `sonar-scanner` ([instalação](#instalação-do-sonarscanner-no-host)), imagem `sonarsource/sonar-scanner-cli`, ou `pysonar` (Python 3.9+). Opcional: [PYTHON-VSCODE-SETUP.md](../PYTHON-VSCODE-SETUP.md).

> **Só o repositório `sonar-local` (sem mono-repo `ambiente`):** os links `../JAVA-SDKMAN-SETUP.md` e `../PYTHON-VSCODE-SETUP.md` podem não existir — instale JDK, Maven e Python pelos meios da sua equipa.

### Instalação do SonarScanner no host

- **macOS:** `brew install sonar-scanner`
- **Linux / Windows / outras:** ZIP oficial e `PATH` — [SonarScanner CLI](https://docs.sonarsource.com/sonarqube-server/10.8/analyzing-source-code/scanners/sonarscanner) (inclui **macOS AArch64**).
- **Sem instalar no host:** [SonarScanner via Docker](#sonarscanner-via-docker).

---

## Acesso e autenticação

### Interface web

- **URL:** http://localhost:9000  
- **Utilizador:** `admin`  
- **Senha:** `Sonarqube123@` (definida na subida do compose)

### Token para análises (local)

Para desenvolvimento local existe um token pré-configurado (nome `sonar-token`). **Defina-o uma vez na shell** e use `$SONAR_TOKEN` em todos os comandos (evita repetição e cópias acidentais para repositórios):

```bash
export SONAR_HOST_URL=http://localhost:9000
export SONAR_TOKEN='sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c'
```

Em CI ou servidores partilhados use segredos do pipeline ou um token criado em **My Account → Security → Tokens**, nunca valores fixos em repositórios públicos.

**Recriar o token na base (opcional):** na pasta do `docker-compose.yml`:

```bash
docker compose exec -T postgres psql -U postgres -d sonar < scripts/insert-token.sql
```

Se falhar na primeira subida, aguarde a UI em http://localhost:9000 e repita, ou veja `docker compose logs` do serviço que aplica o script. Detalhes do SQL: [scripts/insert-token.sql](scripts/insert-token.sql) (tabelas `public.users` / `public.user_tokens`; ajuste se o schema da sua versão diferir).

**Variáveis equivalentes aos `-D`:** `sonar-scanner` e `pysonar` aceitam `SONAR_HOST_URL` e `SONAR_TOKEN` no ambiente; pode omitir `-Dsonar.host.url` e `-Dsonar.token` se estiverem exportadas.

---

## Java

### Recomendado: Maven (`sonar-maven-plugin`)

Na raiz do projeto (com `pom.xml` e plugin configurado):

```bash
mvn clean compile sonar:sonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN"
```

Propriedades opcionais (também em `sonar-project.properties` na raiz, se não quiser duplicar o que o `pom.xml` já define):

| Propriedade | Exemplo |
|-------------|---------|
| `sonar.projectKey` | alinhar ao `artifactId` ou nome único |
| `sonar.projectName` | nome legível |
| `sonar.projectVersion` | ex.: `1.0.0` |

```bash
mvn sonar:sonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.projectVersion=1.0.0
```

Exemplo mínimo de `sonar-project.properties` (quando faz sentido explicitar caminhos):

```properties
sonar.projectKey=<projectKey>
sonar.projectName=<projectKey>
sonar.projectVersion=1.0.0
sonar.sources=src/main/java
sonar.tests=src/test/java
sonar.java.binaries=target/classes
sonar.java.test.binaries=target/test-classes
```

### Gradle

Plugin `org.sonarqube` e task `sonar`. Exemplo de plugin em Groovy:

```groovy
plugins {
  id "org.sonarqube" version "4.4.1.3373"
}
```

```bash
./gradlew sonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN"
```

Multi-módulo e versões do plugin: [Java com Gradle](https://docs.sonarsource.com/sonarqube-server/latest/analyzing-source-code/languages/java/#gradle).

### Cobertura (JaCoCo)

No `pom.xml`, configure `jacoco-maven-plugin` com `prepare-agent` e `report` na fase `verify`. Depois:

```bash
mvn clean verify sonar:sonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.coverage.jacoco.xmlReportPaths=target/site/jacoco/jacoco.xml
```

Referência completa de execuções XML: [documentação SonarQube — Java](https://docs.sonarsource.com/sonarqube-server/latest/analyzing-source-code/languages/java/).

### Alternativa: só SonarScanner (CLI ou Docker)

Sem plugin Maven/Gradle: compile antes (`mvn compile` ou `./gradlew classes`) e indique binários (`sonar.java.binaries`, `sonar.java.test.binaries`). Ver exemplo em [SonarScanner via Docker](#sonarscanner-via-docker).

---

## Python

### Fluxo único

1. Subir o SonarQube (`docker compose up -d` nesta pasta).
2. Ter `sonar-scanner` no host **ou** usar [Docker](#sonarscanner-via-docker).
3. Exportar `SONAR_HOST_URL` e `SONAR_TOKEN` (ver [Autenticação](#acesso-e-autenticação)).
4. Garantir `sonar.projectKey` (obrigatório) e, recomendado, `sonar.projectName`, `sonar.sources`, `sonar.tests`.
5. Opcional: gerar `coverage.xml` antes do scan e definir `sonar.python.coverage.reportPaths`.

**Análise mínima (tudo por linha de comando):**

```bash
sonar-scanner \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src \
  -Dsonar.tests=tests
```

Se existir `sonar-project.properties` com `sonar.projectKey` e caminhos:

```bash
sonar-scanner \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN"
```

| Abordagem | Quando usar |
|-----------|-------------|
| Só `-Dsonar.*` | CI, um comando autocontido, sem ficheiro no repo |
| `sonar-project.properties` | Equipa partilha a mesma config; menos flags na linha de comando |
| `[tool.sonar]` no `pyproject.toml` | Com **pysonar** (ver abaixo); com `sonar-scanner` clássico prefira `sonar-project.properties` |

Exemplo `sonar-project.properties` (layout `src/` + `tests/`):

```properties
sonar.projectKey=<projectKey>
sonar.projectName=<projectKey>
sonar.projectVersion=1.0.0
sonar.sources=src
sonar.tests=tests
sonar.python.version=3.12
```

Projeto flat (código na raiz):

```properties
sonar.projectKey=<projectKey>
sonar.projectName=<projectKey>
sonar.sources=.
sonar.tests=tests
```

### Cobertura (opcional)

Gere **Cobertura XML** (`coverage.xml`). Com pytest:

```bash
pytest --cov=src --cov-report=xml
```

Em `pyproject.toml`, `relative_files = true` ajuda o Sonar a resolver caminhos:

```toml
[tool.coverage.run]
relative_files = true
source = ["src"]
branch = true
```

```bash
sonar-scanner \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src \
  -Dsonar.tests=tests \
  -Dsonar.python.coverage.reportPaths=coverage.xml
```

(Ajuste `--cov=` ao pacote real.)

### pysonar (alternativa pip/uv)

Wrapper em torno do mesmo scanner; opções `-Dsonar.*` iguais a `sonar-scanner`. Requer SonarQube **10.6+** (imagem deste compose).

```bash
pip install pysonar
# ou: uv pip install pysonar
```

```bash
pysonar \
  -Dsonar.host.url="$SONAR_HOST_URL" \
  -Dsonar.token="$SONAR_TOKEN" \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>"
```

Configuração opcional em `pyproject.toml` (sem prefixo `sonar.` nas chaves):

```toml
[tool.sonar]
projectKey = "<projectKey>"
projectName = "<projectKey>"
projectVersion = "1.0.0"
sources = "src"
tests = "tests"
```

Para `sonar.python.version`, prefira `sonar-project.properties` se o suporte em `[tool.sonar]` variar entre versões do pysonar.

---

## SonarScanner via Docker

Analisa o código montado no container **sem** instalar o scanner no host. O SonarQube deste guia corre no **host** (porta 9000). Dentro do container, `http://localhost:9000` é o próprio container — use ligação ao host:

- **Docker Desktop (macOS/Windows):** `SONAR_HOST_URL=http://host.docker.internal:9000`
- **Linux:** acrescente `--add-host=host.docker.internal:host-gateway` ao `docker run` e a mesma `SONAR_HOST_URL`.

No host, reutilize `SONAR_TOKEN` de [Acesso e autenticação](#acesso-e-autenticação) e defina o URL que o **container** usa para alcançar o SonarQube no host:

```bash
export SONAR_SCANNER_URL=http://host.docker.internal:9000
```

**Comando base** (macOS/Windows Docker Desktop). Em Linux, prefixe com `--add-host=host.docker.internal:host-gateway`:

```bash
docker run --rm \
  -e SONAR_HOST_URL="$SONAR_SCANNER_URL" \
  -e SONAR_TOKEN="$SONAR_TOKEN" \
  -v "${PWD}:/usr/src" \
  -w /usr/src \
  sonarsource/sonar-scanner-cli \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src \
  -Dsonar.tests=tests
```

Propriedades podem ir todas em `-Dsonar.*`; `sonar-project.properties` é opcional — ver [Alternatives to sonar-project.properties](https://docs.sonarsource.com/sonarqube-server/10.8/analyzing-source-code/scanners/sonarscanner#sonar-project-properties).

**Permissões:** a imagem costuma usar **uid 1000**; se o mount falhar ao escrever, alinhe dono do diretório ou permissões.

**Cache (opcional):** monte `-v "${HOME}/.sonar-docker-cache:/opt/sonar-scanner/.sonar/cache"` (o utilizador no container precisa de acesso). Ver também `SONAR_USER_HOME` na [documentação do scanner](https://docs.sonarsource.com/sonarqube-server/10.8/analyzing-source-code/scanners/sonarscanner).

**Python com cobertura** (gerar `coverage.xml` no host antes):

```bash
pytest --cov=src --cov-report=xml

docker run --rm \
  -e SONAR_HOST_URL="$SONAR_SCANNER_URL" \
  -e SONAR_TOKEN="$SONAR_TOKEN" \
  -v "${PWD}:/usr/src" \
  -w /usr/src \
  sonarsource/sonar-scanner-cli \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src \
  -Dsonar.tests=tests \
  -Dsonar.python.version=3.12 \
  -Dsonar.python.coverage.reportPaths=coverage.xml
```

**Java (classes no host; preferir Maven/Gradle com plugin):**

```bash
mvn -q compile

docker run --rm \
  -e SONAR_HOST_URL="$SONAR_SCANNER_URL" \
  -e SONAR_TOKEN="$SONAR_TOKEN" \
  -v "${PWD}:/usr/src" \
  -w /usr/src \
  sonarsource/sonar-scanner-cli \
  -Dsonar.projectKey=<projectKey> \
  -Dsonar.projectName="<projectKey>" \
  -Dsonar.sources=src/main/java \
  -Dsonar.tests=src/test/java \
  -Dsonar.java.binaries=target/classes \
  -Dsonar.java.test.binaries=target/test-classes
```

Em CI use segredos para `SONAR_TOKEN`. A Sonar desaconselha antivírus a analisar agressivamente a pasta de análise — pode causar comportamento imprevisível.

---

## Estrutura de pastas (referência)

**Java (Maven)**

```text
projeto/
├── pom.xml
├── src/main/java/
├── src/test/java/
└── sonar-project.properties (opcional)
```

**Python**

```text
projeto/
├── src/          # ou . (flat)
├── tests/
├── pyproject.toml / sonar-project.properties
└── coverage.xml  # após pytest --cov-report=xml
```

---

## Apple Silicon (ARM64)

- O [docker-compose.yml](docker-compose.yml) **não** fixa `platform:` — o Docker Desktop escolhe em geral **arm64** para `sonarqube:10.6.0-community`, `postgres:15-alpine`, `curlimages/curl` e `sonarsource/sonar-scanner-cli` quando disponível.
- Evite `platform: linux/amd64` ou `docker run --platform linux/amd64` sem necessidade (emulação mais lenta).
- Verificação: `docker image inspect <imagem:tag> --format '{{.Architecture}}'` → `arm64`.
- Scanner ZIP no macOS bloqueado: `xattr -dr com.apple.quarantine /caminho/sonar-scanner-...` (doc oficial); irrelevante se usar só a imagem Docker.

---

## Troubleshooting

| Problema | O que verificar |
|----------|-----------------|
| Token inválido | Regenerar em My Account → Security → Tokens; `echo "$SONAR_TOKEN"` |
| SonarQube não sobe | `docker compose logs sonarqube` |
| Postgres | `docker compose ps` e healthcheck do serviço `postgres` |
| Scanner **em Docker** não liga ao servidor no host | `SONAR_HOST_URL=http://host.docker.internal:9000` (não `localhost` dentro do container). Linux: `--add-host=host.docker.internal:host-gateway` |
| Permissões no volume | Container ~**uid 1000**; dono do diretório montado em `/usr/src` |
| pysonar: *SonarQube version too old* | Imagem ≥ 10.6 ([docker-compose.yml](docker-compose.yml)) |
| Coverage (Python) ausente | `coverage.xml`, `sonar.python.coverage.reportPaths`, `relative_files = true` no coverage |
| *Project key is missing* | `-Dsonar.projectKey`, `sonar-project.properties` ou `[tool.sonar]` |
| Java: `sonar.java.binaries` | `mvn compile` / `./gradlew classes` antes do scan; mount com `target/classes` |
| `OutOfMemoryError` no scanner | `export SONAR_SCANNER_JAVA_OPTS="-Xmx512m"` (host) ou `-e SONAR_SCANNER_JAVA_OPTS="-Xmx512m"` (Docker) |
| Mac Apple a correr **amd64** | Evitar `--platform linux/amd64`; confirmar `arm64` na imagem |

Mais ajuda: `docker compose logs -f` e [documentação SonarQube](https://docs.sonarsource.com/sonarqube-server/latest/).

---

## Notas finais

- **Apenas desenvolvimento local** — não expor assim em produção.
- **Tokens:** o valor pré-configurado serve para a stack local; em produção use tokens com permissões mínimas e rotação.
- **Projetos grandes:** aumente memória do container SonarQube se necessário.
