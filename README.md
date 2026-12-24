# Liftup

Aplicativo Flutter de treinos: monta treinos a partir de templates (Push, Pull, Perna) ou de um treino livre, registra séries com carga/repetições, controla o descanso entre séries, calcula recordes pessoais, mantém o histórico localmente e sincroniza a conta e os dados com um banco na nuvem (Supabase).

## Funcionalidades

- **Início**: resumo da semana, volume total, últimos treinos e recordes pessoais.
- **Treino**: templates prontos ou treino livre, tabela de séries com coluna "Anterior", tipos de série (aquecimento, normal, falha, drop), teclado numérico embutido, nota por exercício e timer de descanso configurável por exercício.
- **Relógio**: timer de descanso e cronômetro.
- **Perfil**: estatísticas, gráfico por período (duração, volume ou repetições), histórico completo, compartilhar perfil/treino (texto copiado para a área de transferência) e opções do treino (repetir, compartilhar e excluir).
- **Medidas**: registro local de peso (na unidade exibida), gordura corporal, circunferências e observações, com variação de peso e remoção.
- **Calendário**: visão mensal dos treinos concluídos, com detalhes do dia selecionado.
- **Editar perfil**: avatares locais, sexo, data de nascimento e altura, além de nome, bio e link.
- **Configurações**:
  - **Conta**: cadastro e login reais com Supabase Auth (e-mail e senha), alteração de senha, sair, sincronização automática e botão "Sincronizar agora".
  - **Gerenciar assinatura**: plano PRO simulado localmente com ativação, renovação, cancelamento e expiração.
  - **Notificações**: aviso de descanso concluído, lembrete de treino e resumo semanal exibidos dentro do app no horário escolhido.
  - **Treinos**: descanso e séries padrão, início automático do descanso e confirmação ao descartar.
  - **Privacidade e social**: perfil privado, ocultar estatísticas/histórico no perfil e menções.
  - **Unidades**: kg ou lb (o modelo continua em kg; a conversão ocorre na exibição e na digitação).
  - **Idioma**: português, inglês e espanhol, aplicado na hora.
  - **Tema**: sistema, claro ou escuro.
- **Persistência offline-first**: estado salvo localmente com `shared_preferences` e sincronizado com o Supabase (uma linha por usuário na tabela `public.liftup_states`). Com o app logado e sem internet, as alterações continuam salvas no aparelho e são enviadas quando a conexão voltar.

## Conta e nuvem (Supabase)

1. Crie um projeto gratuito em [supabase.com](https://supabase.com).
2. No **SQL Editor** do projeto, execute o conteúdo de [`supabase/schema.sql`](supabase/schema.sql). Ele cria a tabela `public.liftup_states` com RLS (cada usuário só acessa a própria linha).
3. Em **Authentication → Sign In / Providers → Email**, mantenha o provedor **Email** habilitado. Para testes, desative **Confirm email** (com ele ativo, o usuário precisa confirmar o e-mail antes do primeiro login).
4. A URL e a chave pública (`publishable`/`anon`) do projeto ficam em `lib/cloud.dart` (`supabaseUrl` e `supabasePublishableKey`). Nunca coloque a chave `secret`/`service_role` no app.

### Como a sincronização funciona

- O login/cadastro e a sessão são feitos via Supabase Auth; a senha é protegida pelo Supabase e não é salva em texto puro no aparelho.
- O estado do app (perfil, histórico, treino ativo, recordes, medidas e configurações) é salvo em JSON por usuário.
- Ao criar conta ou logar em um aparelho sem dados na nuvem, o estado local atual é enviado. Se já houver dados na conta, eles são baixados e substituem o cache local.
- Alterações locais são agrupadas e enviadas automaticamente; falhas de rede mantêm o estado local e tentam novamente. O botão **Sincronizar agora** força uma sincronização.
- Ao sair, os dados locais do aparelho são limpos; ao entrar de novo na mesma conta, eles voltam da nuvem.
- A integração usa `dart:io` (HTTP direto para Auth e PostgREST) + `shared_preferences`, sem adicionar pacotes extras ao app.

## Estrutura

- `lib/main.dart`: ponto de entrada, tema, navegação principal, lembretes e retomada da sincronização ao voltar para o app.
- `lib/cloud.dart`: cliente Supabase (Auth + PostgREST), sessão em `shared_preferences` e contrato `CloudBackend`.
- `lib/store.dart`: estado do app, regras de negócio, recordes, persistência local e sincronização offline-first.
- `lib/models.dart`: modelos (`Workout`, `Exercise`, `SetEntry`, `BodyMeasurement`), templates e cálculo de melhor série.
- `lib/settings.dart`: preferências locais (conta em cache, assinatura, notificações, treino, privacidade, unidades, idioma e tema).
- `lib/i18n.dart` e `lib/fmt.dart`: tradução leve e formatação de datas/números.
- `lib/screens/`: telas de Início, Treino, Resumo, Perfil, Histórico, Medidas, Calendário, Configurações e demais telas de preferências.
- `lib/widgets/`: teclado numérico, barra de treino ativo, barra/sheet de descanso, relógio, seletores e gráficos.
- `supabase/schema.sql`: tabela, políticas RLS e trigger de atualização do banco.
- `test/`: testes de widget, de regras do `AppStore` e de sincronização (com backend falso).

## Rodando

```bash
flutter pub get
flutter run
```

## Instalar no celular (Android)

Gere o APK release com todas as ABIs (ARM64, ARMv7 e x86_64):

```bash
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`. Não distribua o `app-debug.apk` gerado pelo `flutter run` no emulador: ele contém apenas a ABI do emulador (x86_64) e fecha com "Liftup parando" em celulares ARM.

## Testes e análise

```bash
flutter analyze
flutter test
```

## Observações

- O app foi prototipado com `material_ui`; mantenha os imports desse pacote para seguir o padrão do projeto.
- Assinatura, notificações e compartilhamento continuam simulações locais: não há cobrança, push do sistema nem dependências externas adicionais para esses recursos.
- A integração com o Supabase requer o projeto configurado (tabela criada). Se a tabela ainda não existir, o app mostra erro de sincronização e mantém os dados salvos localmente.
