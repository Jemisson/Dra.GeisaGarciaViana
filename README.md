# Dra. Geisa Garcia Viana

Aplicação Ruby on Rails 7.1 com PostgreSQL.

## Executar localmente

Requisitos: Ruby **3.4.1**, Bundler **2.5.9**, PostgreSQL em execução e
bibliotecas de desenvolvimento do PostgreSQL (`libpq-dev` no Ubuntu/Debian).

Com RVM, selecione o Ruby e instale as dependências:

```bash
rvm use 3.4.1
gem install bundler -v 2.5.9
bundle install
```

Configure a conexão (substitua as credenciais pelas do seu PostgreSQL):

```bash
export DATABASE_URL='postgresql://USUARIO:SENHA@localhost/dra_geisa_development'
bin/rails db:prepare
bin/rails server
```

O usuário do PostgreSQL precisa ter permissão para criar o banco.
A conexão também pode ser configurada em `config/database.yml`, que não é versionado.

Acesse http://localhost:3000. Para encerrar, pressione `Ctrl+C`.

## Testes

Use um banco exclusivo para testes:

```bash
export DATABASE_URL='postgresql://USUARIO:SENHA@localhost/dra_geisa_test'
RAILS_ENV=test bin/rails db:prepare
bin/rails test
```

O Dockerfile e o deploy com Mina também usam Ruby 3.4.1.
O servidor de deploy precisa ter essa versão instalada no RVM.

## Deploy

O nome da aplicação é `geisa-site`. Ambos os ambientes usam a branch `master` por padrão.

| Ambiente | Servidor | Usuário | Diretório |
| --- | --- | --- | --- |
| Produção | 179.197.76.210 | production | /home/production/geisa-site |
| Staging | 179.199.128.118 | staging | /home/staging/geisa-site |

Na primeira instalação, execute `bundle exec mina production setup` ou
`bundle exec mina staging setup` e preencha `shared/config/database.yml` no servidor
com a configuração do ambiente correspondente (`production` ou `staging`).
Disponibilize também `SECRET_KEY_BASE` no ambiente remoto ou as credenciais
criptografadas com a chave correspondente (`RAILS_MASTER_KEY`).

Depois de publicar as alterações no repositório:

```bash
bundle exec mina production deploy
bundle exec mina staging deploy
```

As variáveis `PRODUCTION_DEPLOY_HOST`, `PRODUCTION_DEPLOY_USER`,
`PRODUCTION_DEPLOY_PORT`, `PRODUCTION_DEPLOY_TO`, `PRODUCTION_DEPLOY_BRANCH` e
`PRODUCTION_RAILS_ENV` permitem alterar os valores de produção. Para staging,
use os mesmos sufixos com o prefixo `STAGING_`.

Para revisar os comandos sem executar o deploy, acrescente `--simulate`.
O servidor web deve apontar para o diretório `current/public` da aplicação;
o deploy solicita a reinicialização por `tmp/restart.txt` (Passenger).
