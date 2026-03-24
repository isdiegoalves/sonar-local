# 🔍 SonarQube - Análise de Qualidade de Código

Este documento fornece instruções completas para configurar, acessar e utilizar o SonarQube em ambiente de desenvolvimento local.

## 📋 Índice

- [Pré-requisitos](#pré-requisitos)
- [Configuração Inicial](#configuração-inicial)
- [Acesso ao SonarQube](#acesso-ao-sonarqube)
- [Autenticação e Token](#autenticação-e-token)
- [Execução de Análises](#execução-de-análises)

---

> ⚠️ **Atenção:** Sempre substitua `<nome-do-projeto>` pelo nome real do seu projeto em todos os comandos e arquivos de configuração apresentados neste guia.

---

## 🔧 Pré-requisitos

- Docker e Docker Compose instalados
- Maven configurado (para projetos Java)
- Acesso ao repositório do projeto

## 🚀 Configuração Inicial

### 1. Subir o Ambiente SonarQube

```bash
docker-compose up -d
```

---

## 🌐 Acesso ao SonarQube

### Interface Web

- **URL**: http://localhost:9000
- **Usuário**: `admin`
- **Senha**: `Sonarqube123@`

> 💡 **Configuração Automática**: A senha é definida automaticamente durante a inicialização do container através do script de configuração no docker-compose.yml.

---

## 🔐 Autenticação e Token

### Token Pré-configurado

Para facilitar o desenvolvimento local, um token de autenticação já está configurado:

- **Nome do token**: `sonar-token`
- **Token**: `sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c`

### Configuração Automática do Token

O token é inserido automaticamente através do script de inicialização. Caso precise recriar:

```bash
# Executar script de inserção de token
docker exec -i sonarqube-db psql -U sonar sonar < scripts/insert-token.sql
```

---

## 🔍 Execução de Análises

### Análise via Maven

Execute o comando abaixo na raiz do projeto Java:

```bash
mvn clean compile sonar:sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c
```

### Análise com Configurações Personalizadas

> ℹ️ **Atenção:** Substitua todos os termos `<nome-do-projeto>` pelo nome real do artifactId do pom.xml seu projeto.

```bash
mvn sonar:sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c \
  -Dsonar.projectKey=<nome-do-projeto> \
  -Dsonar.projectName="<nome-do-projeto>" \
  -Dsonar.projectVersion=1.0.0
```

### Configuração via sonar-project.properties

> ℹ️ **Atenção:** Substitua todos os termos `<nome-do-projeto>` pelo nome real do artifactId do pom.xml seu projeto.
> 
Crie um arquivo `sonar-project.properties` na raiz do projeto:

```properties
sonar.projectKey=<nome-do-projeto>
sonar.projectName=<nome-do-projeto>
sonar.projectVersion=1.0.0
sonar.sources=src/main/java
sonar.tests=src/test/java
sonar.java.binaries=target/classes
sonar.java.test.binaries=target/test-classes
```

---

## 📝 Notas Importantes

> ⚠️ **Ambiente de Desenvolvimento**: Esta configuração é destinada exclusivamente para desenvolvimento local. Não utilize em produção.

> 🔒 **Segurança**: O token fornecido é apenas para uso local. Em ambientes de produção, gere tokens específicos com permissões apropriadas.

> 📊 **Performance**: Para projetos grandes, considere aumentar a memória disponível para o container do SonarQube.

---

## 🆘 Suporte

Em caso de problemas:

1. Verifique os logs dos containers
2. Consulte a documentação oficial do SonarQube
3. Entre em contato com a equipe de DevOps

---

