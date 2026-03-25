--
-- [SCRIPT] Inserção automatizada de token de autenticação no SonarQube
--
-- Objetivo:
--   Criar um token de autenticação padrão para o usuário 'admin',
--   permitindo que desenvolvedores executem análises com o SonarQube
--   localmente sem precisar gerar manualmente um token via interface web.
--
-- Contexto:
--   Este script é utilizado exclusivamente em ambientes de desenvolvimento local.
--   A senha padrão do usuário 'admin' já deve ter sido definida previamente via script de inicialização (ex: sonarqube-init).
--
-- Token gerado:
--   Nome do token          : sonar-token
--   Token em texto claro   : sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c
--   Comando de uso         : mvn sonar:sonar -Dsonar.host.url=http://localhost:9000 -Dsonar.token=sqa_0ef88a3e67b336aa5a6e22ac73ffdc53ef16641c
--
-- Observação:
--   O valor armazenado na base é o hash SHA-256 do token, não o token em si.
--   O token em texto claro deve ser divulgado apenas para fins de uso local controlado.
--   A propriedade 'sonar.login' está obsoleta e será removida em versões futuras do SonarQube.
--   Utilize 'sonar.token' para autenticação, conforme recomendado pela SonarSource.
--

-- Tabelas no schema public (padrão PostgreSQL do SonarQube). Se o seu SonarQube
-- usar outro schema ou versão com DDL diferente, ajuste os nomes qualificados.
INSERT INTO public.user_tokens (
    uuid,                -- Identificador único do token (chave primária)
    user_uuid,           -- Referência ao UUID do usuário 'admin'
    name,                -- Nome amigável do token (exibido no painel do SonarQube)
    token_hash,          -- Hash SHA-256 do token (sqa_...)
    last_connection_date,-- Não utilizado na criação inicial
    created_at,          -- Timestamp em milissegundos (epoch millis)
    "type",              -- Tipo de token: GLOBAL_ANALYSIS_TOKEN
    expiration_date      -- Nulo = sem expiração
)
SELECT
    'AY7OP3mEswVZloTSYkvp', -- UUID fixo para o token (pode ser regenerado conforme necessidade)
    u.uuid,
    'sonar-token',
    'd2baf09dd92e8f180ed483e24369b6c0d2c001f5bf43c35be771ef3e3c506c0f6c6b0f16fa629be23cd53028e0a13572',
    NULL,
    1712857250178,
    'GLOBAL_ANALYSIS_TOKEN',
    NULL
FROM public.users u
WHERE u.login = 'admin'
ON CONFLICT (uuid) DO NOTHING;